"""Render a .glb to a flat PNG with no GPU and no display, for quick inspection.

Usage: python tools/glb_preview.py model.glb preview.png
"""

import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import trimesh
from mpl_toolkits.mplot3d.art3d import Poly3DCollection

VIEWS = [(8, -90, "front"), (18, -140, "three-quarter"), (75, -90, "top")]


def face_colors(mesh):
    try:
        cols = mesh.visual.vertex_colors[:, :3].astype(float) / 255.0
        return cols[mesh.faces].mean(axis=1)
    except Exception:
        return None


def draw(ax, mesh, elev, azim, colours):
    tris = mesh.vertices[mesh.faces]
    normals = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-12
    light = np.array([0.35, 0.45, 0.82])
    light /= np.linalg.norm(light)
    shade = 0.35 + 0.65 * np.clip(normals @ light, 0.0, 1.0)
    base = colours if colours is not None else np.tile([0.72, 0.75, 0.79], (len(tris), 1))
    coll = Poly3DCollection(tris, linewidths=0)
    coll.set_facecolor(np.clip(base * shade[:, None], 0.0, 1.0))
    ax.add_collection3d(coll)
    centre = mesh.vertices.mean(axis=0)
    radius = float(np.abs(mesh.vertices - centre).max()) * 0.62 + 1e-9
    ax.set_xlim(centre[0] - radius, centre[0] + radius)
    ax.set_ylim(centre[1] - radius, centre[1] + radius)
    ax.set_zlim(centre[2] - radius, centre[2] + radius)
    ax.set_box_aspect((1, 1, 1))
    ax.view_init(elev=elev, azim=azim)
    ax.set_axis_off()


def main():
    src, out = sys.argv[1], sys.argv[2]
    mesh = trimesh.load(src, force="mesh")
    colours = face_colors(mesh)
    fig = plt.figure(figsize=(12, 4.4), facecolor="#14161a")
    for i, (elev, azim, label) in enumerate(VIEWS):
        ax = fig.add_subplot(1, 3, i + 1, projection="3d", facecolor="#14161a")
        draw(ax, mesh, elev, azim, colours)
        ax.set_title(label, color="#c9d1d9", fontsize=11)
    fig.suptitle(
        f"{src.split('/')[-1]}  -  {len(mesh.vertices):,} verts, {len(mesh.faces):,} faces",
        color="#e6edf3",
        fontsize=12,
    )
    fig.tight_layout()
    fig.savefig(out, dpi=130, facecolor=fig.get_facecolor())
    print("wrote", out, len(mesh.vertices), "verts")


if __name__ == "__main__":
    main()
