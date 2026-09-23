"""CumulusCI task que aprovisiona la biblioteca de clausulas Plug & Play.

Envuelve scripts/pnp/provision_pnp_clm.py, que hace el trabajo por REST porque
ni DocumentClauseSet ni DocumentAuthoredContent son desplegables como metadata:
Category es un picklist restringido alimentado por los ClauseCatgConfiguration
que existan en la org, asi que el id solo se conoce en tiempo de ejecucion.

Se ejecuta en dos etapas porque el .docx del template lleva el guid de cada
DocumentAuthoredContent incrustado en su SDT:

    clauses           -> categoria, clause set y las 6 clausulas + manifiesto
    authored-content  -> activa el template desplegado y le asocia las clausulas
"""

import subprocess
import sys
from pathlib import Path

try:
    from cumulusci.core.tasks import BaseTask
    from cumulusci.core.exceptions import TaskOptionsError, CommandException
except ImportError:
    BaseTask = object
    TaskOptionsError = Exception
    CommandException = Exception

SCRIPT = Path("scripts/pnp/provision_pnp_clm.py")
TIMEOUT_SECONDS = 600
STAGES = ("clauses", "authored-content")


class ProvisionPnpClmLibrary(BaseTask):
    """Crea las clausulas Plug & Play o las asocia al template de contrato."""

    salesforce_task = True

    task_options = {
        "stage": {
            "description": (
                "Etapa a ejecutar: 'clauses' crea categoria, clause set y clausulas; "
                "'authored-content' activa el template y le asocia las clausulas."
            ),
            "required": True,
        },
    }

    def _run_task(self):
        stage = self.options.get("stage")
        if stage not in STAGES:
            raise TaskOptionsError(
                f"stage debe ser uno de {', '.join(STAGES)}. Recibido: {stage!r}"
            )

        # El script llama a `sf org display --target-org`, que no entiende el alias
        # de CCI: hay que pasarle el username.
        username = getattr(self.org_config, "username", None)
        if not username:
            raise TaskOptionsError(
                "La org no tiene username. Esta task necesita una org conectada."
            )

        repo_root = Path(self.project_config.repo_root)
        script = repo_root / SCRIPT
        if not script.exists():
            raise TaskOptionsError(f"No existe {SCRIPT} en {repo_root}")

        command = [
            sys.executable,
            str(script),
            "--stage",
            stage,
            "--org",
            username,
        ]
        self.logger.info(f"Aprovisionando la biblioteca CLM Plug & Play (etapa: {stage})")

        try:
            result = subprocess.run(
                command,
                cwd=str(repo_root),
                capture_output=True,
                text=True,
                check=False,
                timeout=TIMEOUT_SECONDS,
            )
        except subprocess.TimeoutExpired:
            raise CommandException(
                f"provision_pnp_clm.py no termino en {TIMEOUT_SECONDS} segundos."
            )

        for line in result.stdout.splitlines():
            self.logger.info(f"  {line}")

        if result.returncode != 0:
            for line in result.stderr.splitlines():
                self.logger.error(f"  {line}")
            raise CommandException(
                f"provision_pnp_clm.py --stage {stage} fallo con codigo {result.returncode}."
            )
