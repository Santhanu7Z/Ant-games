"""Registry of every role. Each lead is its own sculpt in leads/; they share only the skeleton and the tools."""
import importlib

LEADS = dict(pip="Pip", juniper="Juniper", ember="Ember", moss="Moss", onyx="Onyx", commander="Commander", child="Child", carver="Carver", queen="Queen", vale="Vale", mint="Mint", elder="Thistle", burl="Burl")


def make(role):
    return getattr(importlib.import_module("leads." + role), LEADS[role])()


ROLES = list(LEADS)
