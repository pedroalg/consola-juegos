"""Nube, la gata gris: el mismo esqueleto que Bigotes con otros colores. python3 nube.py salida/ [animación...]"""
import kit3d
NUBE = {'#f0913a': '#a4aec2', '#dc7226': '#828ca2', '#9c3f14': '#4c556c', '#fbeed6': '#fafafc', '#f8c890': '#eef0f6', '#f6b468': '#c0c8d8', '#fff6e6': '#ffffff', '#f4e6cc': '#f4e8c8',
        '#234a86': '#d09a24', '#16284c': '#7a5212', '#7a5230': '#3e4a62', '#9a6c40': '#5c6a84', '#cc2a30': '#1f9a94', '#7ed048': '#f4c22c', '#d8b868': '#f4f0e0'}
from bichos import *
if __name__ == '__main__':
    kit3d.CMAP.update(NUBE); setup(int(os.environ.get('SPP', '16'))); render_all('nube', gato, pose_gato, an_gato(), BOX['gato'], sys.argv[1], sys.argv[2:])
