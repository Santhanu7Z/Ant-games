"""Who is who: proportions, colours, costume and movement style for every role in the art bible."""
from sculpt import *
from body import Body, spec, lr
import costume as K


def pip():
    b = Body(spec())
    K.neckerchief(b, b.accent)
    K.forked_staff(b)
    return b, dict(hold="staff", left="hip", low="hips")


ROLES = dict(pip=pip)
