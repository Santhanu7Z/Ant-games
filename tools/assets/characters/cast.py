"""Registry of every role. Each lead is its own sculpt in leads/; they share only the skeleton and the tools."""
import importlib

LEADS = dict(sorrel="Sorrel", pip="Pip", juniper="Juniper", ember="Ember", moss="Moss", onyx="Onyx", commander="Commander", child="Child", carver="Carver", queen="Queen", vale="Vale", mint="Mint", elder="Thistle", burl="Burl")


# Rank and file: one module, a class for each colony.
RANKS = dict(worker_leafcutter="LeafcutterWorker", soldier_leafcutter="LeafcutterSoldier", soldier_fire="FireSoldier", soldier_carpenter="CarpenterSoldier", soldier_weaver="WeaverSoldier", soldier_trapjaw="TrapjawSoldier")


QUEENS = dict(queen_fire="FireQueen", queen_carpenter="CarpenterQueen", queen_weaver="WeaverQueen", queen_trapjaw="TrapjawQueen")


def make(role):
    if role in QUEENS:
        return getattr(importlib.import_module("leads.queens"), QUEENS[role])()
    if role in RANKS:
        return getattr(importlib.import_module("leads.ranks"), RANKS[role])()
    return getattr(importlib.import_module("leads." + role), LEADS[role])()


ROLES = list(LEADS) + list(RANKS) + list(QUEENS)
