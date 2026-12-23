"""Seamless Cycles motion and density fields for the two exhausts."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'detail'))
from finishes import finish, level, material, noise, weight


def exhaust():
    material('Tailpipe • lateral roll / convection / density')
    roll = noise('Rolling eddies', 2.31, 5.01, .581, .676, (.981, 1.244))
    rising = noise('Thermal drift', 3.29, 4.92, .523, .733, (1.286, .85))
    fine = noise('Condensation', 10.14, 4.46, .667, .541)
    folds = noise('Shear', 4.818, 5.56, .583, .875, (1.061, 1.491))
    finish('exhaust', [level(roll, 2.227), level(rising, 2.113),
                       level(weight(folds, fine, .281), 2.891)], 512)


if __name__ == '__main__':
    exhaust()
