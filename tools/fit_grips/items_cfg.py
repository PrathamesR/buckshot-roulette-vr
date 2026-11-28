import sys; sys.path.insert(0,'/tmp/an')
import numpy as np, grips
H=grips.parse_hold()
# (key in ITEM_HOLD, model, hide)
ITEMS=[('beer','item_beer can'),('cigarettes','item_cigarettes'),('expired medicine','item_expired medicine'),('handsaw','item_handsaw'),
       ('magnifying glass','item_magnifying glass'),('handcuffs','item_handcuffs'),('adrenaline','item_adrenaline')]
def make(key,model,scale_mul=1.0):
    it=grips.Item(model,hold=H[key],name=key)
    it.k=it.k*scale_mul; it.size_m=it.size_m*scale_mul
    return it
