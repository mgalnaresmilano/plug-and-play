#!/usr/bin/env python3
"""Aprovisiona la biblioteca de clausulas Plug & Play y las asocia al template.

Se ejecuta en dos etapas porque hay una dependencia circular entre el .docx y la
org: el SDT que se inyecta en el Word tiene que llevar el mismo guid que el
DocumentAuthoredContent, y ese guid se decide aqui.

    1. --stage clauses          crea categoria, clause set y las 6 clausulas, y
                                escribe el manifiesto con ids y guids.
    2. (generate_pnp_contract_template.py + deploy del DocumentTemplate)
    3. --stage authored-content vincula las clausulas al template ya desplegado.

Ambas etapas son idempotentes: se busca por nombre antes de crear.

Uso:
    python scripts/pnp/provision_pnp_clm.py --stage clauses --org plug-and-play
    python scripts/pnp/provision_pnp_clm.py --stage authored-content --org plug-and-play
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from pnp_clm_clauses import (  # noqa: E402
    CATEGORY_DEVELOPER_NAME,
    CATEGORY_LABEL,
    CLAUSE_SET_NAME,
    CLAUSES,
    LANGUAGE,
    clause_html,
)

API = "v66.0"
TEMPLATE_NAME = "PlugAndPlay_Contract_Template"
MANIFEST = Path("build/pnp_clm_manifest.json")


class OrgClient:
    def __init__(self, alias: str) -> None:
        proc = subprocess.run(
            ["sf", "org", "display", "--target-org", alias, "--json"],
            capture_output=True,
            text=True,
            check=True,
        )
        result = json.loads(proc.stdout)["result"]
        self.token = result["accessToken"]
        self.url = result["instanceUrl"].rstrip("/")

    def _request(self, method: str, path: str, body: dict | None = None) -> dict:
        data = json.dumps(body).encode("utf-8") if body is not None else None
        req = urllib.request.Request(f"{self.url}{path}", data=data, method=method)
        req.add_header("Authorization", f"Bearer {self.token}")
        req.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(req) as resp:
                raw = resp.read().decode("utf-8")
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode("utf-8")
            raise SystemExit(f"{method} {path} -> HTTP {exc.code}: {detail}") from exc

    def query(self, soql: str) -> list[dict]:
        path = f"/services/data/{API}/query/?q={urllib.parse.quote(soql)}"
        return self._request("GET", path).get("records", [])

    def create(self, sobject: str, body: dict) -> str:
        return self._request("POST", f"/services/data/{API}/sobjects/{sobject}", body)["id"]

    def patch(self, sobject: str, record_id: str, body: dict) -> None:
        self._request("PATCH", f"/services/data/{API}/sobjects/{sobject}/{record_id}", body)


def soql_escape(value: str) -> str:
    return value.replace("\\", "\\\\").replace("'", "\\'")


def ensure_category(org: OrgClient) -> str:
    """Devuelve el id de 15 caracteres, que es el que admite el picklist Category."""
    rows = org.query(
        "SELECT Id FROM ClauseCatgConfiguration "
        f"WHERE DeveloperName = '{soql_escape(CATEGORY_DEVELOPER_NAME)}'"
    )
    if rows:
        record_id = rows[0]["Id"]
        print(f"  [skip] categoria {CATEGORY_DEVELOPER_NAME} ya existe ({record_id[:15]})")
    else:
        record_id = org.create(
            "ClauseCatgConfiguration",
            {
                "DeveloperName": CATEGORY_DEVELOPER_NAME,
                "MasterLabel": CATEGORY_LABEL,
                "UsageType": "ContractClauseCategory",
                "Language": LANGUAGE,
                "Description": "Clausulas contractuales del programa de membresia Plug & Play.",
            },
        )
        print(f"  [ok] categoria {CATEGORY_DEVELOPER_NAME} creada ({record_id[:15]})")
    return record_id[:15]


def ensure_clause_set(org: OrgClient, category_id_15: str) -> str:
    rows = org.query(
        f"SELECT Id, DefaultLanguage FROM DocumentClauseSet "
        f"WHERE Name = '{soql_escape(CLAUSE_SET_NAME)}'"
    )
    if rows:
        record_id = rows[0]["Id"]
        if not rows[0].get("DefaultLanguage"):
            # La UI agrupa por Category x DefaultLanguage y oculta los sets sin
            # idioma; el campo no se puede parchear, hay que borrar y recrear.
            raise SystemExit(
                f"El clause set {CLAUSE_SET_NAME} ({record_id}) no tiene DefaultLanguage "
                "y no es parcheable. Borralo junto con sus clausulas y vuelve a ejecutar."
            )
        print(f"  [skip] clause set {CLAUSE_SET_NAME} ya existe ({record_id})")
        return record_id

    record_id = org.create(
        "DocumentClauseSet",
        {
            "Name": CLAUSE_SET_NAME,
            "Category": category_id_15,
            "DefaultLanguage": LANGUAGE,
        },
    )
    print(f"  [ok] clause set {CLAUSE_SET_NAME} creado ({record_id})")
    return record_id


def ensure_clauses(org: OrgClient, clause_set_id: str) -> list[dict]:
    existing = {
        row["Name"]: row
        for row in org.query(
            "SELECT Id, Name, Status FROM DocumentClause "
            f"WHERE DocumentClauseSetId = '{clause_set_id}'"
        )
    }

    provisioned: list[dict] = []
    for index, clause in enumerate(CLAUSES, start=1):
        name = str(clause["name"])
        row = existing.get(name)
        if row:
            clause_id = row["Id"]
            print(f"  [skip] clausula {index}. {name} ya existe ({row['Status']})")
        else:
            clause_id = org.create(
                "DocumentClause",
                {
                    "Name": name,
                    "Content": clause_html(clause),
                    "Format": "Rich_Text",
                    "DocumentClauseSetId": clause_set_id,
                    "Status": "Draft",
                    "Version": 1,
                    "Language": LANGUAGE,
                },
            )
            org.patch("DocumentClause", clause_id, {"Status": "Active"})
            print(f"  [ok] clausula {index}. {name} creada y activada")

        provisioned.append(
            {
                "name": name,
                "heading": clause["heading"],
                "id": clause_id,
                # El guid enlaza el SDT del docx con el DocumentAuthoredContent.
                "guid": f"pnp-clm-{index}-{clause_id[-8:]}",
            }
        )
    return provisioned


def stage_clauses(org: OrgClient) -> None:
    category_id = ensure_category(org)
    clause_set_id = ensure_clause_set(org, category_id)
    clauses = ensure_clauses(org, clause_set_id)

    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(
        json.dumps(
            {
                "categoryId": category_id,
                "clauseSetId": clause_set_id,
                "clauseSetName": CLAUSE_SET_NAME,
                "clauses": clauses,
            },
            indent=2,
            ensure_ascii=False,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"  [ok] manifiesto escrito en {MANIFEST}")


def activate_template(org: OrgClient, template_id: str, status: str, is_active: bool) -> None:
    """El deploy de metadata deja el template en Draft aunque el XML diga Active."""
    if status == "Active" and is_active:
        print(f"  [skip] template {TEMPLATE_NAME} ya esta activo")
        return
    org.patch("DocumentTemplate", template_id, {"Status": "Active", "IsActive": True})
    print(f"  [ok] template {TEMPLATE_NAME} activado")


def stage_authored_content(org: OrgClient) -> None:
    if not MANIFEST.exists():
        raise SystemExit(f"Falta {MANIFEST}. Ejecuta antes --stage clauses.")
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))

    rows = org.query(
        "SELECT Id, Status, IsActive FROM DocumentTemplate "
        f"WHERE Name = '{soql_escape(TEMPLATE_NAME)}' "
        "AND UsageType = 'Contract_Lifecycle_Management' "
        "ORDER BY LastModifiedDate DESC LIMIT 1"
    )
    if not rows:
        raise SystemExit(f"No existe el DocumentTemplate {TEMPLATE_NAME}. Desplegalo antes.")
    template_id = rows[0]["Id"]
    activate_template(org, template_id, rows[0]["Status"], rows[0]["IsActive"])

    linked = {
        row["StandardContentObjectId"]
        for row in org.query(
            "SELECT StandardContentObjectId FROM DocumentAuthoredContent "
            f"WHERE ReferenceObjectId = '{template_id}' "
            "AND ContentType = 'StandardDocumentClause'"
        )
    }

    for clause in manifest["clauses"]:
        if clause["id"] in linked:
            print(f"  [skip] {clause['name']} ya asociada al template")
            continue
        org.create(
            "DocumentAuthoredContent",
            {
                "ReferenceObjectId": template_id,
                "ReferenceObjectRecordType": "DocumentTemplate",
                "ContentType": "StandardDocumentClause",
                "StandardContentObjectType": "DocumentClause",
                "StandardContentObjectId": clause["id"],
                "DocAuthoredContentIdentifier": clause["guid"],
                "ContentGenerationSource": "StandardContent",
                "IsReviewed": False,
                "IsLibraryAdditionRequested": False,
            },
        )
        print(f"  [ok] {clause['name']} asociada al template")
        time.sleep(0.3)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage", required=True, choices=["clauses", "authored-content"])
    parser.add_argument("--org", default="plug-and-play")
    args = parser.parse_args()

    org = OrgClient(args.org)
    if args.stage == "clauses":
        stage_clauses(org)
    else:
        stage_authored_content(org)
    return 0


if __name__ == "__main__":
    sys.exit(main())
