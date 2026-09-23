#!/usr/bin/env python3
"""Catalogo de las clausulas de biblioteca Plug & Play.

Lo consumen dos scripts que no pueden divergir:

  - provision_pnp_clm.py crea los DocumentClause en la org con este contenido.
  - generate_pnp_contract_template.py escribe el mismo texto en el .docx y lo
    envuelve en SDTs para que el Contracts Connector for Word los reconozca.

Si el texto del docx y el del DocumentClause no coinciden, el add-in marca la
clausula como modificada respecto a la biblioteca.
"""

from __future__ import annotations

CATEGORY_DEVELOPER_NAME = "Plug_and_Play"
CATEGORY_LABEL = "Plug & Play"
CLAUSE_SET_NAME = "Plug and Play Membership"
LANGUAGE = "es"

# El orden es el de aparicion en el contrato.
CLAUSES: list[dict[str, object]] = [
    {
        "name": "Confidencialidad y Proteccion de la Informacion",
        "heading": "1. CONFIDENCIALIDAD Y PROTECCIÓN DE LA INFORMACIÓN",
        "paragraphs": [
            "Ambas partes se obligan a mantener en estricta confidencialidad toda la "
            "información técnica, comercial y estratégica intercambiada durante la vigencia "
            "de la membresía, incluyendo los planes de producto, las métricas de negocio y "
            "la identidad de las startups presentadas en los procesos de scouting.",
            "La obligación de confidencialidad subsiste durante tres (3) años desde la "
            "terminación del contrato. Queda excluida la información que sea de dominio "
            "público, que el receptor ya poseyera legítimamente o cuya divulgación venga "
            "impuesta por una autoridad competente.",
        ],
    },
    {
        "name": "Propiedad Intelectual y Uso de Marca",
        "heading": "2. PROPIEDAD INTELECTUAL Y USO DE MARCA",
        "paragraphs": [
            "Cada parte conserva la titularidad de su propiedad intelectual preexistente. "
            "Los materiales, playbooks e informes de investigación entregados por Plug & "
            "Play se licencian al cliente de forma no exclusiva, intransferible y limitada "
            "al uso interno durante la vigencia del contrato.",
            "El cliente autoriza a Plug & Play a usar su denominación y logotipo en "
            "comunicaciones del ecosistema y a publicar el caso de éxito del programa. "
            "Cualquier otro uso de marca requiere aprobación previa y por escrito.",
        ],
    },
    {
        "name": "Exclusividad Sectorial",
        "heading": "3. EXCLUSIVIDAD SECTORIAL",
        "paragraphs": [
            "Durante la vigencia de la membresía, Plug & Play no incorporará al mismo "
            "vertical y programa a un competidor directo del cliente sin comunicárselo "
            "previamente. Esta exclusividad se limita al vertical contratado y no restringe "
            "la actividad de Plug & Play en otros verticales ni en otras ubicaciones.",
            "La exclusividad decae automáticamente si el cliente incurre en impago o si "
            "comunica su intención de no renovar.",
        ],
    },
    {
        "name": "Alcance de Servicios y Niveles de Entrega",
        "heading": "4. ALCANCE DE SERVICIOS Y NIVELES DE ENTREGA",
        "paragraphs": [
            "El precio base de la membresía cubre los workshops de innovación y las horas "
            "de soporte de marketing indicados en la sección de condiciones económicas. Los "
            "servicios que excedan ese alcance se facturan como add-on al precio de lista "
            "vigente, previa aceptación del cliente.",
            "Plug & Play se compromete a asignar un Program Manager en los diez (10) días "
            "hábiles siguientes a la firma, a entregar el informe de investigación de "
            "mercado con periodicidad semestral y a confirmar la agenda de cada workshop "
            "con quince (15) días naturales de antelación.",
        ],
    },
    {
        "name": "Cancelacion y Reembolso",
        "heading": "5. CANCELACIÓN Y REEMBOLSO",
        "paragraphs": [
            "El cliente puede resolver el contrato por incumplimiento grave de Plug & Play "
            "si este no lo subsana en el plazo de treinta (30) días desde la notificación "
            "fehaciente. En ese supuesto se reembolsará la parte proporcional de la cuota "
            "correspondiente a los servicios no prestados.",
            "La resolución anticipada por conveniencia del cliente no da derecho a "
            "reembolso de las cuotas devengadas, dado que el descuento aplicado está "
            "condicionado al cumplimiento del compromiso de permanencia.",
        ],
    },
    {
        "name": "Renovacion y Revision de Tarifas",
        "heading": "6. RENOVACIÓN Y REVISIÓN DE TARIFAS",
        "paragraphs": [
            "La membresía se renueva por periodos sucesivos de doce (12) meses salvo "
            "que cualquiera de las partes comunique su voluntad de no renovar con sesenta "
            "(60) días naturales de antelación a la fecha de vencimiento.",
            "Plug & Play podrá revisar las tarifas en cada renovación aplicando como "
            "máximo la variación del IPC interanual. El cliente dispone de preferencia de "
            "renovación sobre las condiciones económicas del periodo en curso.",
        ],
    },
]


def clause_html(clause: dict[str, object]) -> str:
    """Cuerpo de la clausula tal y como se guarda en DocumentClause.Content."""
    return "".join(f"<p>{p}</p>" for p in clause["paragraphs"])


def clause_plain_text(clause: dict[str, object]) -> str:
    """Texto plano para calcular el checksum del SDT en el docx."""
    return "\n".join([str(clause["heading"]), *clause["paragraphs"]])
