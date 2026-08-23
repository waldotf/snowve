Snowve
===============


# Overview

This snowve repo is a collection of mods for the Civilization V game. Different branches may hold different mods that are entirely distinct.

## Branches

- `snowve`: the production version of the snowve mod, the main one maintained in this repo
- `snowve-dev`: the development branch for snowve
- `ffa`: an external mod kept here for mod switching
- `skirm`: a teamer variant modded and developed externally
- `sleeping-mod` a high tempo ffa mod

## Development

The implementation of features can be split between the XML, lua, and C++. In general, when a feature can be implemented in XML, prefer this approach.

The main XML files to use as a reference for the current implementations are `Override\CIV5Units.xml` and `Override\CIV5Units_Mongol.xml`. The last definition in these files are the final override and what will actually take effect.

If a change is made, please update the documentation of the feature in the CIV5Units_Mongol.