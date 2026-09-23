#!/usr/bin/env python3
"""Inserta la seccion "Contexto Plug & Play" en un FlexiPage o en un Layout.

Los campos PnP viven en unpackaged/post_pnp_fields. Cada objeto se renderiza de
una forma distinta y hay que tocar el artefacto correcto:

  - Quote usa el FlexiPage RLM_Quote_Record_Page.
  - Opportunity NO tiene FlexiPage asignada: cae en la pagina por defecto, que
    renderiza el page layout clasico "RLM Opportunity Layout". Anadir la seccion
    solo al FlexiPage de Opportunity no cambia nada en pantalla.

Se opera sobre el XML recuperado de la org (no sobre templates/) porque
assemble_and_deploy_ux no debe ejecutarse contra la org de demo: reconstruiria
todos los layouts, profiles y flexipages y pisaria la configuracion manual.

Uso:
    python scripts/pnp/add_pnp_context_section.py \
        --flexipage tmp_flexi_retrieve/flexipages/RLM_Quote_Record_Page.flexipage-meta.xml \
        --object Quote

    python scripts/pnp/add_pnp_context_section.py \
        --layout "tmp_layout_retrieve/layouts/Opportunity-RLM Opportunity Layout.layout-meta.xml" \
        --object Opportunity
"""

from __future__ import annotations

import argparse
import sys
import uuid
import xml.etree.ElementTree as ET
from pathlib import Path

NS = "http://soap.sforce.com/2006/04/metadata"
SECTION_LABEL = "Contexto Plug & Play"

# Campo -> columna (1 o 2). El orden dentro de cada columna es el de esta lista.
FIELDS = {
    "Opportunity": [
        ("PnP_Opportunity_Type__c", 1),
        ("PnP_Primary_Location__c", 1),
        ("PnP_Primary_Vertical__c", 1),
        ("PnP_Executive_Sponsor__c", 1),
        ("PnP_Innovation_Committee_Date__c", 1),
        ("PnP_Business_Case__c", 1),
        ("PnP_Expected_Scope__c", 1),
        ("PnP_Main_Competitor__c", 2),
        ("PnP_Competitive_Position__c", 2),
        ("PnP_Risk_Level__c", 2),
        ("PnP_Decision_Process__c", 2),
        ("PnP_Risk_Notes__c", 2),
    ],
    "Quote": [
        ("PnP_Membership_Term__c", 1),
        ("PnP_Workshops_Included__c", 1),
        ("PnP_Marketing_Hours__c", 1),
        ("PnP_Event_Format__c", 1),
        ("PnP_Kickoff_Date__c", 1),
        ("PnP_Program_Manager__c", 1),
        ("PnP_Discount_Approver__c", 2),
        ("PnP_Approval_Date__c", 2),
        ("PnP_Discount_Rationale__c", 2),
        ("PnP_Delivery_Scope__c", 2),
    ],
    # Contract se renderiza con el layout clasico "Contract Layout": es el que
    # ProfileLayout asigna al record type ContractLifecycleManagement, no el
    # "RLM Contract Layout" que vive en templates/ y cuelga del record type Master.
    "Contract": [
        ("PnP_Source_Quote_Number__c", 1),
        ("PnP_Opportunity_Name__c", 1),
        ("PnP_Membership_Term__c", 1),
        ("PnP_Contract_Value__c", 1),
        ("PnP_Kickoff_Date__c", 1),
        ("PnP_Renewal_Date__c", 1),
        ("PnP_Executive_Sponsor__c", 1),
        ("PnP_Workshops_Included__c", 2),
        ("PnP_Marketing_Hours__c", 2),
        ("PnP_Event_Format__c", 2),
        ("PnP_Program_Manager__c", 2),
        ("PnP_Discount_Approver__c", 2),
        ("PnP_Discount_Rationale__c", 2),
        ("PnP_Business_Case__c", 2),
    ],
}

# Seccion existente tras la que se inserta la nueva.
ANCHOR_LABEL = {
    "Opportunity": "Opportunity Information",
    "Quote": "Quote Information",
    "Contract": "Contract Information",
}


def q(tag: str) -> str:
    return f"{{{NS}}}{tag}"


def sub(parent: ET.Element, tag: str, text: str | None = None) -> ET.Element:
    el = ET.SubElement(parent, q(tag))
    if text is not None:
        el.text = text
    return el


def component_property(parent: ET.Element, name: str, value: str) -> None:
    prop = sub(parent, "componentInstanceProperties")
    sub(prop, "name", name)
    sub(prop, "value", value)


def build_column_facet(facet_name: str, fields: list[str]) -> ET.Element:
    """Facet que contiene los fieldInstance de una columna."""
    region = ET.Element(q("flexiPageRegions"))
    for field in fields:
        item = sub(region, "itemInstances")
        inst = sub(item, "fieldInstance")
        props = sub(inst, "fieldInstanceProperties")
        sub(props, "name", "uiBehavior")
        sub(props, "value", "none")
        sub(inst, "fieldItem", f"Record.{field}")
        sub(inst, "identifier", f"Record{field}Field")
    sub(region, "name", facet_name)
    sub(region, "type", "Facet")
    return region


def build_columns_facet(facet_name: str, column_facets: list[str], suffix: str) -> ET.Element:
    """Facet contenedor que referencia las columnas de la seccion."""
    region = ET.Element(q("flexiPageRegions"))
    for idx, col_facet in enumerate(column_facets, start=1):
        item = sub(region, "itemInstances")
        inst = sub(item, "componentInstance")
        component_property(inst, "body", col_facet)
        sub(inst, "componentName", "flexipage:column")
        sub(inst, "identifier", f"flexipage_column_{suffix}{idx}")
    sub(region, "name", facet_name)
    sub(region, "type", "Facet")
    return region


def build_field_section(columns_facet: str, suffix: str) -> ET.Element:
    item = ET.Element(q("itemInstances"))
    inst = sub(item, "componentInstance")
    component_property(inst, "columns", columns_facet)
    component_property(inst, "horizontalAlignment", "true")
    component_property(inst, "label", SECTION_LABEL)
    sub(inst, "componentName", "flexipage:fieldSection")
    sub(inst, "identifier", f"flexipage_fieldSection_{suffix}")
    return item


def find_section_host(root: ET.Element, anchor_label: str) -> tuple[ET.Element, int]:
    """Devuelve la region que contiene la seccion ancla y el indice tras ella."""
    for region in root.findall(q("flexiPageRegions")):
        items = list(region)
        for idx, item in enumerate(items):
            if item.tag != q("itemInstances"):
                continue
            inst = item.find(q("componentInstance"))
            if inst is None:
                continue
            name = inst.find(q("componentName"))
            if name is None or name.text != "flexipage:fieldSection":
                continue
            for prop in inst.findall(q("componentInstanceProperties")):
                pname = prop.find(q("name"))
                pvalue = prop.find(q("value"))
                if pname is not None and pname.text == "label" and pvalue is not None:
                    if pvalue.text == anchor_label:
                        return region, idx + 1
    raise SystemExit(f"No se encontro la seccion ancla '{anchor_label}' en el FlexiPage")


def already_present(root: ET.Element) -> bool:
    for prop in root.iter(q("componentInstanceProperties")):
        name = prop.find(q("name"))
        value = prop.find(q("value"))
        if name is not None and name.text == "label" and value is not None:
            if value.text == SECTION_LABEL:
                return True
    return False


def build_layout_section(obj: str) -> ET.Element:
    """layoutSections equivalente para el page layout clasico."""
    section = ET.Element(q("layoutSections"))
    sub(section, "customLabel", "true")
    sub(section, "detailHeading", "true")
    sub(section, "editHeading", "true")
    sub(section, "label", SECTION_LABEL)
    for column in (1, 2):
        col = sub(section, "layoutColumns")
        for field, c in FIELDS[obj]:
            if c != column:
                continue
            item = sub(col, "layoutItems")
            sub(item, "behavior", "Edit")
            sub(item, "field", field)
    sub(section, "style", "TwoColumnsTopToBottom")
    return section


def layout_already_present(root: ET.Element) -> bool:
    for section in root.findall(q("layoutSections")):
        label = section.find(q("label"))
        if label is not None and label.text == SECTION_LABEL:
            return True
    return False


def patch_layout(path: Path, obj: str) -> int:
    ET.register_namespace("", NS)
    tree = ET.parse(str(path))
    root = tree.getroot()

    if layout_already_present(root):
        print(f"  [skip] {path.name} ya tiene la seccion '{SECTION_LABEL}'")
        return 0

    sections = root.findall(q("layoutSections"))
    anchor = ANCHOR_LABEL[obj]
    insert_at = None
    for section in sections:
        label = section.find(q("label"))
        if label is not None and label.text == anchor:
            insert_at = list(root).index(section) + 1
            break
    if insert_at is None:
        raise SystemExit(f"No se encontro la seccion ancla '{anchor}' en el Layout")

    root.insert(insert_at, build_layout_section(obj))
    ET.indent(tree, space="    ")
    tree.write(str(path), encoding="UTF-8", xml_declaration=True)
    print(
        f"  [ok] {path.name}: seccion '{SECTION_LABEL}' "
        f"con {len(FIELDS[obj])} campos tras '{anchor}'"
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--flexipage", type=Path)
    source.add_argument("--layout", type=Path)
    parser.add_argument("--object", required=True, choices=sorted(FIELDS))
    args = parser.parse_args()

    if args.layout is not None:
        return patch_layout(args.layout, args.object)

    ET.register_namespace("", NS)
    tree = ET.parse(str(args.flexipage))
    root = tree.getroot()

    if already_present(root):
        print(f"  [skip] {args.flexipage.name} ya tiene la seccion '{SECTION_LABEL}'")
        return 0

    suffix = f"pnp{args.object.lower()}"
    col1 = [f for f, c in FIELDS[args.object] if c == 1]
    col2 = [f for f, c in FIELDS[args.object] if c == 2]

    col1_facet = f"Facet-{uuid.uuid4()}"
    col2_facet = f"Facet-{uuid.uuid4()}"
    columns_facet = f"Facet-{uuid.uuid4()}"

    # Las regiones Facet se declaran antes de la region que las consume.
    regions = [
        build_column_facet(col1_facet, col1),
        build_column_facet(col2_facet, col2),
        build_columns_facet(columns_facet, [col1_facet, col2_facet], suffix),
    ]
    first_region_idx = list(root).index(root.find(q("flexiPageRegions")))
    for offset, region in enumerate(regions):
        root.insert(first_region_idx + offset, region)

    host, insert_at = find_section_host(root, ANCHOR_LABEL[args.object])
    host.insert(insert_at, build_field_section(columns_facet, suffix))

    ET.indent(tree, space="    ")
    tree.write(str(args.flexipage), encoding="UTF-8", xml_declaration=True)
    print(
        f"  [ok] {args.flexipage.name}: seccion '{SECTION_LABEL}' "
        f"con {len(col1) + len(col2)} campos tras '{ANCHOR_LABEL[args.object]}'"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
