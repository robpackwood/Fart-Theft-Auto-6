"""Rebuild the layered Blender shop displays, optionally selecting room IDs."""
from displays import shoot
from vendor import parcels
from cellar import cellar
from laundrette import laundry
from diner import diner
from roaster import roaster
from tailor import tailor
from travel import travel
from delicatessen import deli

SHOPS={
    8:parcels,
    9:cellar,
    10:laundry,
    11:diner,
    12:roaster,
    13:tailor,
    14:travel,
    15:deli,
}

if __name__=='__main__':
    shoot(SHOPS)
