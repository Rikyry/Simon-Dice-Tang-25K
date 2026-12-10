// Tecla para pulsador de 12 x 12 mm. Cotas en milímetros.
// Exportar con F6. La cara para impresión UV apoya sobre la cama.
pieza="A"; // [A,B]
elevacion=1.40; // [0.00:0.10:2.50]
alivio=0.50; // [0.00:0.10:0.80]
$fn=96;
assert(pieza=="A"||pieza=="B");
assert(elevacion>=0 && elevacion<=2.50 && alivio>=0 && alivio<=0.80);

module disco(r,a,b,n=64){translate([0,0,a])cylinder(h=b-a,r=r,$fn=n);}
module lamina(a,b){translate([0,0,a])linear_extrude(height=b-a,convexity=12)children();}
module rect_red(w,h,r){
    hull()for(x=[-1,1],y=[-1,1])translate([x*(w/2-r),y*(h/2-r)])circle(r=r,$fn=24);
}
module placa(x,y,w,h,r,a,b){translate([x,y,0])lamina(a,b)rect_red(w,h,r);}
module bloque(x,y,w,h,a,b){translate([x-w/2,y-h/2,a])cube([w,h,b-a]);}
module girar(perfil){rotate_extrude($fn=96,convexity=12)polygon(perfil);}
function polar(r,a)=[r*cos(a),r*sin(a)];
module sector(d,medio,a,b){
    lamina(a,b)polygon(concat([[0,0]],[for(i=[0:14])polar(22,d-medio+i*medio/7)]));
}
module ranura(d,rc,l,w,z0,z1){
    rotate([0,0,d])union(){
        bloque(rc,0,l,w,z0,z1);
        translate([rc,0,z1])rotate([0,90,0])disco(w/2,-l/2,l/2,32);
    }
}
module pinza(k=0){
    // A recupera el primer diámetro de agarre del modelo original.
    // B cierra 0,18 mm el agarre cerca de la boca y 0,08 mm en el fondo.
    entrada=(7.20-.18*k)/2; agarre=(6.66-.18*k)/2; fondo=(6.36-.08*k)/2;
    bajo=36.50+alivio; cuello=36.79+alivio; tope=39.50;
    union(){
        difference(){
            girar([[0,bajo],[4.37,bajo],[4.47,bajo+.12],[4.47,40.86],
                   [4.72,42.36],[4.72,42.90],[0,42.90]]);
            girar([[0,bajo-.08],[entrada,bajo-.08],[entrada,bajo],[agarre,cuello],
                   [fondo,tope],[fondo,tope+.08],[3.35,tope+.37],[3.35,42.42],[0,42.42]]);
            for(d=[0,90,180,270])ranura(d,4.55,3.64,.86,36.25,41.97);
        }
        // El pulsador apoya en el centro. Las cuatro paredes flexionan de forma independiente.
        disco(2.46,tope,42.80);
    }
}
module cuerpo(k=0){
    union(){
        translate([0,0,elevacion])girar([[0,44.54],[21.15,44.54],[21.5,44.89],[21.5,46.50],[20.8,47.2],[0,47.2]]);
        difference(){
            union(){
                girar([[12.83,34.02],[13.78,34.02],[14.18,34.46],[14.2,35],
                       [14.2,44.58+elevacion],[12.65,44.58+elevacion],[12.65,42.80],[12.83,41.30]]);
                placa(0,14.18,2.7,2.45,.4,37.25,44.61+elevacion);
                for(d=[60,240])intersection(){
                    girar([[13.7,34.14],[13.86,34.14],[15.40,35.64],[15.40,35.78],
                           [15.27,35.91],[14.18,35.97],[13.7,35.97]]);
                    sector(d,10.75,33,37);
                }
            }
            for(d=[60,240],s=[-1,1])ranura(d+14.1*s,14.1,5.6,1,33.7,42.75);
        }
        pinza(k);disco(4.90,42.65,44.65+elevacion);
        for(d=[90,180,325])rotate([0,0,d])bloque(8.05,0,12.6,1.60,42.48,44.59+elevacion);
    }
}

module tapa(k=0){
    difference(){
        cuerpo(k);
        // Despeja el soporte interior sin cortar la pared tubular.
        translate([4,13.72,33.2])cube([7,4,3.3]);
    }
}
translate([0,0,47.20+elevacion])rotate([180,0,0])tapa(pieza=="B"?1:0);
