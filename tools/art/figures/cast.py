"""Who they are: the numbers of every body. Faces come from the sheets (likeness.py), clothes from wardrobe modules."""
from types import SimpleNamespace as NS

CAST = {
    "rick": NS(body={"macro": dict(gender=1, muscle=.62, weight=.42, african=.35)}, joints=dict(shoulder=(.186, .448), thigh_at=(.095, -.05))),
    "tdog": NS(body={"macro": dict(gender=1, muscle=.9, weight=.62)}, joints=dict(shoulder=(.206, .448), hands=1.1, girth=1.04, thigh_at=(.106, -.05))),
    "affy": NS(body={"macro": dict(gender=1, muscle=.62, weight=.82)}, joints=dict(shoulder=(.2, .442), hands=1.08, girth=1.10, thigh_at=(.102, -.05))),
    "bd": NS(body={"macro": dict(gender=1, muscle=.35, weight=.3)}, joints=dict(shoulder=(.176, .442))),
    "moist": NS(body={"macro": dict(gender=1, muscle=.6, weight=1.0)}, joints=dict(shoulder=(.216, .439), hands=1.1, girth=1.17, thigh_at=(.11, -.05))),
    "old_man": NS(body={"macro": dict(gender=1, age=1.0, muscle=.42, weight=.45)}, joints=dict(hip=.92, shoulder=(.178, .440), neck=.575, thigh=.43, thigh_at=(.095, -.05)),
                  face={"nose-hump-incr": .6, "nose-scale-vert-incr": .4, "nose-volume-incr": .3, "forehead-scale-vert-incr": .2, "ear-scale-incr": .5}),
    "lapper": NS(body={"macro": dict(gender=1, muscle=.66, weight=.55)}, joints=dict(shoulder=(.194, .446), girth=1.02, thigh_at=(.099, -.05))),
    "bunny": NS(body={"macro": dict(gender=.05, muscle=.72, weight=.6, african=.75)}, joints=dict(shoulder=(.17, .442), hands=.95)),
}


def dress(name, log=print):
    """-> (Human, [Part])"""
    import importlib
    import json
    import pathlib

    from .dresser import Dresser
    from .human import Human
    c = CAST[name]
    file = pathlib.Path(__file__).parent / f"faces/{name}.json"
    face = json.loads(file.read_text())["face"] if file.exists() else c.face
    h = Human(c.body, face, **c.joints)
    D = Dresser(h, log)
    importlib.import_module("figures." + name).dress(D)
    return h, D.parts
