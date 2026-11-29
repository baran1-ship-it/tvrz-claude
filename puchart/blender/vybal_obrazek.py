"""Vybalí jeden zabalený obrázek z .blend (Dim's Arboretum má textury jen uvnitř dim_arboretum.blend).
  /opt/bl/bin/python blender/vybal_obrazek.py <soubor.blend> <jmeno_obrazku> <vystup.png>"""
import sys
import bpy
blend, jmeno, out = sys.argv[-3:]
bpy.ops.wm.open_mainfile(filepath=blend)
im = bpy.data.images[jmeno]
im.filepath_raw = out
im.save()
print("VYBALENO", jmeno)
