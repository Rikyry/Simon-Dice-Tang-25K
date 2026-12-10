// Cierre trasero para la carcasa de 160 mm. Todas las cotas están en mm.
// En el modelo montado, Z=0 es el canto de la caja y +Z apunta al interior.
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const here = path.dirname(fileURLToPath(import.meta.url))
const kernel = await import('./lib/manifold.mjs')
export const api = await kernel.default({
  wasmBinary: fs.readFileSync(path.join(here, 'lib/manifold.wasm'))
})
api.setup()
const { Manifold: Solid, CrossSection: Section } = api

export const fit = {
  rim: 79, plate: 2.0, guide: 71.10, inner: 68.80, guideHeight: 2.25,
  lugRadius: 75.55, lugStart: 4.00, lugTop: 6.40, turn: 26,
  lugs: [[50, 6.2], [170, 4.5], [290, 4.5]],
  latchRadius: 72.85, latchTravel: 1.55
}
const p = fit
const polar = (r, deg) => {
  const t = deg * Math.PI / 180
  return [r * Math.cos(t), r * Math.sin(t)]
}
function points(r, a, b) {
  const count = Math.ceil(Math.abs(b - a) / 1.25)
  return Array.from({length: count + 1}, (_, i) => polar(r, a + (b - a) * i / count))
}
const outline = vertices => new Section([vertices], 'EvenOdd')
const arc = (r, R, a, b) => outline([...points(R, a, b), ...points(r, b, a)])
const raise = (section, z1, z2) => section.extrude(z2-z1).translate([0, 0, z1])
const sector = (r, R, a, b, z1, z2) => raise(arc(r,R,a,b), z1, z2)
const lathe = profile => outline(profile).revolve(288)

function plate() {
  const base = lathe([[0,-p.plate],[p.rim-.5,-p.plate],[p.rim,-p.plate+.5],
                      [p.rim,0],[0,0]])
  const vents = []
  for (const side of [-1, 1]) {
    for (const dx of [-6.5,0,6.5]) {
      const length = 24 - Math.abs(dx)*.55
      const x = 44*side + dx
      const slot = Section.square([.30, length-3.30], true).offset(1.65, 'Round', 2, 32)
      vents.push(raise(slot.translate([x,0]), -p.plate-1, 1))
    }
  }
  // La ranura deja libre el muelle. La ventana exterior da acceso al pulsador de apertura.
  const relief = sector(65.60,72.40,-13,14.50,-p.plate-1,1)
  const window = sector(66.10,81,3.20,15.20,-p.plate-1,1)
  // Flecha de cierre y referencia de alineación grabadas en la cara plana.
  const arrow = outline([...points(57.25,102,117),polar(59.2,117),polar(56.6,121.4),
                         polar(54,117),...points(55.95,117,102)])
  const index = outline([polar(60,7.7),polar(64,9.4),polar(60,11.1)])
  return Solid.difference([base,relief,window,...vents,
    raise(arrow,-p.plate-.25,-p.plate+.40),raise(index,-p.plate-.25,-p.plate+.40)])
}

function collar() {
  const guide = lathe([[p.inner,-.25],[p.guide,-.25],[p.guide,p.guideHeight-.35],
                       [p.guide-.35,p.guideHeight],[p.inner,p.guideHeight]])
  return guide.subtract(sector(65,74,-13.45,15.65,-1,4))
}

function lug(center, half) {
  const a = center - half, b = center + half
  // El apoyo ensanchado nace en la placa. El ala queda por detrás del carril.
  const root = sector(68.1,p.guide,a-1.8,b+1.8,-.35,p.lugTop)
  const flange = sector(68.4,p.lugRadius+1,a,b,p.lugStart,p.lugTop+.1)
  const chamfer = lathe([[0,-1],[p.lugRadius,-1],[p.lugRadius,p.lugTop-.4],
                        [p.lugRadius-.40,p.lugTop],[0,p.lugTop]])
  return root.add(flange.intersect(chamfer))
}

function latch(travel) {
  // La raíz solapa 5° con el collar. El extremo libre se oprime hacia el centro.
  const stem = sector(69.10,p.guide,-18,12.20,-p.plate,4.65)
  const pad = sector(68.1,70.60,5.2,12.05,-p.plate,3.25)
  const tooth = outline([polar(70.55,6.20), ...points(p.latchRadius,6.2,8.60),
                         polar(70.85,12.10),polar(70.35,12.10)])
  const bevel = lathe([[0,.12],[71.05,.12],[p.latchRadius,1.92],
                       [p.latchRadius,3.15],[0,3.15]])
  const catchPart = raise(tooth,.12,3.15).intersect(bevel)
  const spring = Solid.union([stem,pad,catchPart])
  if (!travel) return spring
  // Posición de comprobación geométrica, sin calcular tensiones del material.
  return spring.warp(point => {
    const angle = Math.atan2(point[1],point[0])*180/Math.PI
    const u = Math.max(0, Math.min(1, (angle+13)/18.2))
    const scale = 1 - travel*u*u*(3-2*u)/Math.hypot(point[0],point[1])
    point[0] *= scale
    point[1] *= scale
  })
}

export function makeLid(travel=0) {
  const lid = Solid.union([plate(),collar(),...p.lugs.map(v=>lug(...v)),latch(travel)])
  const clean = lid.simplify(.00001)
  if (clean.status() !== 'NoError' || clean.decompose().length !== 1) {
    throw new Error('Revisar la unión de la tapa')
  }
  return clean
}

export function toStl(solid) {
  const mesh = solid.getMesh()
  const triangles = mesh.triVerts.length / 3
  const data = Buffer.alloc(84 + 50*triangles)
  data.write('Simon Dice | Tapa de giro con tope exterior 158 mm | mm',0,'ascii')
  data.writeUInt32LE(triangles,80)
  const vertex = id => Array.from(mesh.vertProperties.slice(id*mesh.numProp,id*mesh.numProp+3))
  for (let t=0; t<triangles; ++t) {
    const [a,b,c] = Array.from(mesh.triVerts.slice(3*t,3*t+3),vertex)
    const u=b.map((v,k)=>v-a[k]), v=c.map((v,k)=>v-a[k])
    const n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
    const length=Math.hypot(...n)
    if (length<1e-10) throw new Error('Triángulo degenerado '+t)
    let pos=84+50*t
    for (const value of [...n.map(x=>x/length),...a,...b,...c]) {
      data.writeFloatLE(value,pos)
      pos+=4
    }
  }
  return data
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const lid=makeLid().translate([0,0,p.plate])
  const out=path.resolve(process.argv[2] || '02_Tapa_giro_con_tope.stl')
  fs.mkdirSync(path.dirname(out),{recursive:true})
  fs.writeFileSync(out,toStl(lid))
  console.log(out, lid.boundingBox(), lid.volume(), lid.numTri())
}
