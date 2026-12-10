from pathlib import Path
import os, sys, subprocess, shutil
root=Path(__file__).resolve().parents[1]
os.chdir(root)
temp=Path('sim/salida')
temp.mkdir(parents=True,exist_ok=True)
fuentes=sorted(i.as_posix() for i in Path('src').glob('*.v'))
def tool(name):
    return Path(shutil.which(name) or (Path('C:/iverilog/bin')/(name+'.exe'))).as_posix()
def lanzar(args, carpeta):
    r=subprocess.run(args, cwd=carpeta, capture_output=True, input=b'', timeout=600,
                     creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
    print((r.stdout+r.stderr).decode('utf8','replace'),end='',flush=True)
    r.check_returncode()
def ejecutar(nombre):
    f='tb_'+nombre
    print('Simulando',nombre,flush=True)
    (temp/(f+'.f')).write_text('\n'.join(fuentes+['sim/'+f+'.sv'])+'\n',encoding='ascii')
    lanzar([tool('iverilog'),'-g2012','-s',f,'-o',(temp/(f+'.vvp')).as_posix(),'-f',(temp/(f+'.f')).as_posix()],root)
    lanzar([tool('vvp'),f+'.vvp'],temp)
for n in sys.argv[1:] or ['juego','audio','plazo','plus','vistas','lcd','integracion']:
    ejecutar(n)
