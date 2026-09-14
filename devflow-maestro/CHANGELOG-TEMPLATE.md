# Changelog del template

Cambios del **template**, no de ningún proyecto. Un proyecto ya instanciado mira esta lista para
decidir qué traerse — nada se propaga solo.

Formato de cada entrada: qué cambió, **el caso que lo motivó**, y si un proyecto viejo necesita
hacer algo. Sin el caso, la entrada no sirve: dentro de seis meses nadie va a saber si esa regla
resolvía algo o era una idea de una tarde.

---

## 1.0.0

Primera versión. Reproduce la arquitectura DevFlow de su primera instancia real, quitándole todo
lo del cliente y sumando lo que esa instancia aprendió corriendo meses en producción.

**Incluye:** 10 agentes · 13 comandos `/df-*` · motor de 12 fases con 5 compuertas · 3 skills de
standards + 8 plantillas de stack + molde para agregar más · 4 capas de protección de la rama
principal · reportes de velocity y rework locales · `/df-setup` para instanciarlo.

**Diferencias contra el blueprint original:** ver `DELTA-vs-BLUEPRINT.md` — nueve puntos, cada uno
con el caso que lo motivó.

**Qué hacer si vienes de una instancia anterior:** nada automático. Lee el delta y trae lo que te
sirva, empezando por las fases 7.9 y 11, que son las que más se notan.
