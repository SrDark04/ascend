"""Guías de técnica (fase 1), redactadas para Ascend.

Contenido ORIENTATIVO de técnica general: no sustituye la supervisión de un
profesional. Clave = nombre exacto del ejercicio en el seed.
Campos: prep (preparación), steps (ejecución), cues (claves), errors
(errores comunes), safety (seguridad, opcional).
"""

G = {}

def g(name, prep, steps, cues, errors, safety=None):
    G[name] = dict(prep=prep, steps=steps, cues=cues, errors=errors, safety=safety)

BAR_SAFETY = 'Si vas a acercarte al fallo, usa topes de seguridad o pide a alguien que te asista.'

# --- Piernas -----------------------------------------------------------------
g('Sentadilla con barra',
  ['Coloca la barra en el rack a la altura de la parte media del pecho.',
   'Apoya la barra sobre la parte alta de la espalda (no sobre el cuello) y agárrala con las manos a una anchura cómoda.',
   'Sácala del rack con un paso atrás y separa los pies un poco más que la anchura de las caderas, con las puntas ligeramente hacia fuera.'],
  ['Toma aire y tensa el abdomen como si fueras a recibir un empujón.',
   'Baja flexionando caderas y rodillas a la vez, como si te sentaras entre los talones.',
   'Desciende hasta donde puedas mantener la espalda neutra y los talones apoyados.',
   'Sube empujando el suelo con todo el pie hasta quedar de pie.'],
  ['Rodillas en la misma dirección que las puntas de los pies.',
   'Peso repartido en todo el pie, sin despegar los talones.',
   'Pecho orgulloso y espalda neutra durante todo el recorrido.'],
  ['Juntar las rodillas hacia dentro al subir.',
   'Redondear la zona lumbar al final de la bajada.',
   'Subir primero la cadera y dejar el pecho atrás.'],
  BAR_SAFETY)

g('Sentadilla frontal',
  ['Coloca la barra en el rack a la altura de los hombros.',
   'Apóyala sobre la parte delantera de los hombros, cerca del cuello, con los codos altos y los dedos sujetando la barra.',
   'Sácala del rack y separa los pies a la anchura de las caderas o un poco más.'],
  ['Toma aire y tensa el abdomen.',
   'Baja manteniendo el tronco lo más vertical posible y los codos altos.',
   'Desciende hasta donde mantengas la espalda neutra.',
   'Sube empujando el suelo sin dejar caer los codos.'],
  ['Codos apuntando hacia delante durante todo el movimiento.',
   'Rodillas alineadas con las puntas de los pies.'],
  ['Dejar caer los codos: la barra se va hacia delante.',
   'Inclinar demasiado el tronco.'],
  BAR_SAFETY)

g('Sentadilla goblet con mancuerna',
  ['Sujeta una mancuerna en vertical, pegada al pecho, con ambas manos bajo el disco superior.',
   'Separa los pies algo más que la anchura de las caderas, con las puntas ligeramente hacia fuera.'],
  ['Tensa el abdomen.',
   'Baja entre las piernas manteniendo la mancuerna pegada al pecho y el tronco erguido.',
   'Desciende hasta donde mantengas la espalda neutra.',
   'Sube empujando el suelo con todo el pie.'],
  ['Codos por dentro de las rodillas al bajar.',
   'Talones siempre apoyados.'],
  ['Separar la mancuerna del cuerpo.',
   'Juntar las rodillas al subir.'])

g('Sentadilla hack',
  ['Apoya la espalda y los hombros en las almohadillas de la máquina.',
   'Coloca los pies en la plataforma a la anchura de las caderas.',
   'Quita los seguros de la máquina.'],
  ['Baja de forma controlada flexionando las rodillas.',
   'Desciende hasta donde mantengas la zona lumbar apoyada en el respaldo.',
   'Sube empujando la plataforma con todo el pie sin bloquear las rodillas de golpe.',
   'Al terminar, vuelve a poner los seguros.'],
  ['Espalda siempre en contacto con el respaldo.',
   'Rodillas en la dirección de las puntas de los pies.'],
  ['Despegar la zona lumbar al bajar mucho.',
   'Bloquear las rodillas con un golpe al subir.'])

g('Prensa de piernas',
  ['Siéntate con la espalda y la cadera bien apoyadas en el respaldo.',
   'Coloca los pies en la plataforma a la anchura de las caderas.',
   'Extiende las piernas y quita los seguros.'],
  ['Baja la plataforma de forma controlada flexionando las rodillas.',
   'Detente antes de que la cadera se despegue del asiento.',
   'Empuja con todo el pie hasta casi extender las piernas.',
   'Al terminar, vuelve a poner los seguros.'],
  ['Cadera y zona lumbar siempre apoyadas.',
   'Rodillas alineadas con las puntas de los pies.'],
  ['Bajar tanto que la cadera se levanta del asiento.',
   'Bloquear las rodillas de golpe arriba.',
   'Empujar solo con las puntas de los pies.'],
  'Nunca quites las manos de los seguros hasta tener la plataforma controlada.')

g('Sentadilla búlgara',
  ['Colócate de espaldas a un banco, a una zancada de distancia.',
   'Apoya el empeine del pie trasero sobre el banco y sujeta una mancuerna en cada mano.'],
  ['Baja flexionando la rodilla delantera hasta que la trasera se acerque al suelo.',
   'Mantén el tronco estable y el peso sobre la pierna delantera.',
   'Sube empujando con el pie delantero.',
   'Completa las repeticiones y cambia de pierna.'],
  ['Rodilla delantera alineada con el pie.',
   'Pie delantero completamente apoyado.'],
  ['Colocar el pie delantero demasiado cerca del banco.',
   'Dejar que la rodilla delantera se vaya hacia dentro.'],
  'Empieza sin peso hasta dominar el equilibrio.')

g('Zancadas con mancuernas',
  ['De pie, con los pies a la anchura de las caderas y una mancuerna en cada mano.'],
  ['Da un paso largo hacia delante.',
   'Baja hasta que la rodilla trasera se acerque al suelo, con el tronco erguido.',
   'Empuja con el pie delantero para volver a la posición inicial.',
   'Alterna las piernas o completa una serie con cada una.'],
  ['Rodilla delantera alineada con el pie.',
   'Paso lo bastante largo para que el talón delantero no se despegue.'],
  ['Dar un paso demasiado corto.',
   'Golpear la rodilla trasera contra el suelo.'])

g('Extensión de cuádriceps',
  ['Ajusta el respaldo para que tus rodillas queden alineadas con el eje de la máquina.',
   'Coloca el rodillo sobre la parte baja de las espinillas, por encima de los tobillos.',
   'Sujeta las asas laterales.'],
  ['Extiende las rodillas hasta casi estirar las piernas.',
   'Mantén un instante arriba.',
   'Baja de forma controlada.'],
  ['Espalda apoyada y cadera en el asiento.',
   'Movimiento controlado en ambos sentidos.'],
  ['Dar impulso con la cadera.',
   'Dejar caer el peso en la bajada.'])

g('Peso muerto convencional',
  ['Colócate con la barra sobre la mitad del pie y los pies a la anchura de las caderas.',
   'Agarra la barra por fuera de las piernas con los brazos estirados.',
   'Baja la cadera hasta que las espinillas toquen la barra, con el pecho alto y la espalda neutra.'],
  ['Toma aire, tensa el abdomen y «aprieta» la barra contra el cuerpo.',
   'Empuja el suelo con las piernas y extiende la cadera, con la barra pegada al cuerpo.',
   'Termina de pie, con la cadera extendida, sin echarte hacia atrás.',
   'Baja la barra invirtiendo el movimiento: primero la cadera hacia atrás y después las rodillas.'],
  ['La barra sube en línea recta, rozando las piernas.',
   'Espalda neutra de principio a fin.',
   'Hombros por encima o ligeramente por delante de la barra al empezar.'],
  ['Redondear la espalda.',
   'Alejar la barra del cuerpo.',
   'Hiperextender la zona lumbar al terminar.'],
  'Es un ejercicio técnico: aprende la posición con poco peso y aumenta poco a poco.')

g('Peso muerto sumo',
  ['Separa mucho los pies, con las puntas hacia fuera, y coloca la barra sobre la mitad del pie.',
   'Agarra la barra por dentro de las piernas con los brazos estirados.',
   'Baja la cadera con el pecho alto y las rodillas abiertas hacia las puntas.'],
  ['Tensa el abdomen y empuja el suelo «hacia fuera» con los pies.',
   'Sube extendiendo cadera y rodillas a la vez, con la barra pegada al cuerpo.',
   'Termina de pie y baja controlando.'],
  ['Rodillas abiertas en la dirección de los pies.',
   'Tronco más vertical que en el peso muerto convencional.'],
  ['Dejar que las rodillas se cierren.',
   'Levantar la cadera antes que la barra.'])

g('Peso muerto rumano con barra',
  ['De pie, con la barra en las manos a la anchura de los hombros y los pies a la anchura de las caderas.',
   'Rodillas ligeramente flexionadas.'],
  ['Lleva la cadera hacia atrás mientras la barra baja pegada a los muslos.',
   'Baja hasta notar estiramiento en la parte posterior del muslo, manteniendo la espalda neutra.',
   'Vuelve extendiendo la cadera y apretando los glúteos.'],
  ['El movimiento es de cadera, no de espalda.',
   'La flexión de rodillas apenas cambia.',
   'Barra cerca de las piernas.'],
  ['Redondear la espalda para bajar más.',
   'Convertirlo en una sentadilla doblando mucho las rodillas.'])

g('Peso muerto rumano con mancuernas',
  ['De pie, con una mancuerna en cada mano delante de los muslos.',
   'Rodillas ligeramente flexionadas.'],
  ['Lleva la cadera hacia atrás mientras las mancuernas bajan cerca de las piernas.',
   'Baja hasta notar estiramiento en la parte posterior del muslo, con la espalda neutra.',
   'Vuelve extendiendo la cadera.'],
  ['Espalda neutra todo el recorrido.', 'Mancuernas cerca del cuerpo.'],
  ['Redondear la espalda.', 'Bajar las mancuernas lejos del cuerpo.'])

g('Hip thrust con barra',
  ['Siéntate en el suelo con la parte alta de la espalda apoyada en un banco.',
   'Coloca la barra sobre la cadera (usa una almohadilla) y los pies apoyados a la anchura de las caderas.'],
  ['Empuja con los talones y eleva la cadera hasta alinear hombros, cadera y rodillas.',
   'Aprieta los glúteos un instante arriba.',
   'Baja la cadera de forma controlada.'],
  ['Arriba, las espinillas quedan más o menos verticales.',
   'Barbilla ligeramente hacia el pecho.'],
  ['Arquear la zona lumbar para subir más.',
   'Pies demasiado cerca o demasiado lejos.'])

g('Puente de glúteos',
  ['Túmbate boca arriba con las rodillas flexionadas y los pies apoyados a la anchura de las caderas.',
   'Brazos a los lados.'],
  ['Empuja con los talones y eleva la cadera hasta alinear hombros, cadera y rodillas.',
   'Aprieta los glúteos un instante arriba.',
   'Baja de forma controlada.'],
  ['El esfuerzo sale de los glúteos, no de la zona lumbar.'],
  ['Arquear la espalda al subir.'])

g('Curl femoral tumbado',
  ['Túmbate boca abajo con las rodillas justo por fuera del borde del banco.',
   'Coloca el rodillo sobre la parte baja de las pantorrillas, por encima de los talones.',
   'Sujeta las asas.'],
  ['Flexiona las rodillas llevando los talones hacia los glúteos.',
   'Mantén un instante arriba.',
   'Baja de forma controlada sin dejar caer el peso.'],
  ['Cadera pegada al banco.'],
  ['Levantar la cadera para ayudarte.', 'Bajar sin control.'])

g('Curl femoral sentado',
  ['Ajusta el respaldo para que las rodillas queden alineadas con el eje de la máquina.',
   'Coloca el rodillo bajo las pantorrillas y baja la almohadilla sobre los muslos.'],
  ['Flexiona las rodillas llevando los talones hacia abajo y atrás.',
   'Mantén un instante al final.',
   'Vuelve de forma controlada.'],
  ['Espalda apoyada y muslos sujetos.'],
  ['Hacer el recorrido incompleto.', 'Soltar el peso en la vuelta.'])

g('Elevación de talones de pie en máquina',
  ['Colócate bajo las almohadillas con la parte delantera de los pies en el borde de la plataforma.',
   'Piernas casi estiradas.'],
  ['Baja los talones hasta notar estiramiento en la pantorrilla.',
   'Sube sobre las puntas de los pies lo más alto que puedas.',
   'Mantén un instante arriba y baja despacio.'],
  ['Recorrido completo: abajo estirado, arriba contraído.'],
  ['Rebotar abajo.', 'Doblar las rodillas para ayudarte.'])

g('Elevación de talones sentado',
  ['Siéntate con la parte delantera de los pies en la plataforma y la almohadilla sobre los muslos, cerca de las rodillas.'],
  ['Baja los talones hasta notar estiramiento.',
   'Sube sobre las puntas de los pies.',
   'Mantén un instante arriba y baja despacio.'],
  ['Movimiento lento y completo.'],
  ['Rebotar abajo.', 'Recorrido corto.'])

g('Abducción de cadera en máquina',
  ['Siéntate con la espalda apoyada y las almohadillas por fuera de las rodillas.'],
  ['Separa las piernas empujando hacia fuera.',
   'Mantén un instante en la apertura máxima cómoda.',
   'Vuelve de forma controlada.'],
  ['Espalda apoyada y movimiento controlado.'],
  ['Dar impulso con el tronco.', 'Dejar que el peso cierre las piernas de golpe.'])

g('Aducción de cadera en máquina',
  ['Siéntate con la espalda apoyada y las almohadillas por dentro de las rodillas.',
   'Ajusta la apertura inicial a una posición cómoda.'],
  ['Junta las piernas apretando hacia dentro.',
   'Vuelve de forma controlada hasta la posición inicial.'],
  ['No fuerces una apertura inicial que te resulte incómoda.'],
  ['Dejar que el peso abra las piernas de golpe.'])

g('Hiperextensiones',
  ['Colócate en el banco de hiperextensiones con el borde del apoyo justo bajo la cadera.',
   'Sujeta los pies bajo los rodillos y cruza los brazos sobre el pecho.'],
  ['Baja el tronco flexionando la cadera, con la espalda neutra.',
   'Sube extendiendo la cadera y apretando los glúteos hasta alinear el tronco con las piernas.'],
  ['El movimiento sale de la cadera.'],
  ['Subir por encima de la línea del cuerpo arqueando la zona lumbar.'])

g('Swing con kettlebell',
  ['Coloca la kettlebell un poco por delante de ti y separa los pies algo más que la anchura de las caderas.',
   'Agárrala con ambas manos llevando la cadera hacia atrás, con la espalda neutra.'],
  ['Lleva la kettlebell hacia atrás entre las piernas.',
   'Extiende la cadera con fuerza y deja que los brazos acompañen la kettlebell hasta la altura del pecho.',
   'Deja que baje y vuelve a llevar la cadera hacia atrás.'],
  ['El impulso sale de la cadera, no de los brazos.',
   'Arriba, el cuerpo queda recto y los glúteos apretados.'],
  ['Hacer una sentadilla en vez de una bisagra de cadera.',
   'Levantar la kettlebell con los hombros.'],
  'Asegúrate de tener espacio libre delante y detrás.')

# --- Pecho -------------------------------------------------------------------
g('Press de banca con barra',
  ['Túmbate en el banco con los ojos bajo la barra.',
   'Agarra la barra algo más abierto que los hombros.',
   'Junta las escápulas, apoya los pies firmes en el suelo y mantén los glúteos en el banco.'],
  ['Saca la barra del soporte con los brazos estirados.',
   'Bájala de forma controlada hasta rozar la parte media-baja del pecho.',
   'Empuja hasta estirar los brazos, sin despegar los hombros del banco.'],
  ['Codos ligeramente cerrados respecto al tronco, no a 90°.',
   'Muñecas firmes, alineadas sobre los codos.',
   'Escápulas juntas todo el tiempo.'],
  ['Rebotar la barra en el pecho.',
   'Despegar la cadera del banco.',
   'Abrir los codos completamente hacia los lados.'],
  BAR_SAFETY)

g('Press de banca con mancuernas',
  ['Siéntate con las mancuernas sobre los muslos y túmbate llevándolas a la altura del pecho.',
   'Junta las escápulas y apoya los pies en el suelo.'],
  ['Empuja las mancuernas hacia arriba hasta casi estirar los brazos.',
   'Bájalas de forma controlada a los lados del pecho.'],
  ['Codos ligeramente cerrados respecto al tronco.',
   'Muñecas firmes sobre los codos.'],
  ['Bajar sin control.', 'Chocar las mancuernas arriba.'],
  'Al terminar, apoya las mancuernas en los muslos antes de incorporarte; no las sueltes por los lados.')

g('Press inclinado con mancuernas',
  ['Ajusta el banco con una inclinación moderada.',
   'Siéntate y túmbate llevando las mancuernas a la altura de la parte alta del pecho.',
   'Junta las escápulas y apoya los pies.'],
  ['Empuja las mancuernas hacia arriba hasta casi estirar los brazos.',
   'Bájalas de forma controlada a los lados de la parte alta del pecho.'],
  ['Escápulas juntas y pecho alto.'],
  ['Inclinar demasiado el banco: el trabajo pasa a los hombros.',
   'Arquear en exceso la espalda.'])

g('Press de pecho en máquina',
  ['Ajusta el asiento para que las asas queden a la altura de la mitad del pecho.',
   'Apoya la espalda y junta las escápulas.'],
  ['Empuja las asas hasta casi estirar los brazos.',
   'Vuelve de forma controlada hasta notar estiramiento en el pecho.'],
  ['Espalda siempre apoyada.'],
  ['Despegar los hombros del respaldo.', 'Soltar el peso en la vuelta.'])

g('Aperturas con mancuernas',
  ['Túmbate en un banco plano con las mancuernas sobre el pecho y las palmas enfrentadas.',
   'Codos ligeramente flexionados.'],
  ['Abre los brazos en arco hasta notar estiramiento en el pecho.',
   'Vuelve juntando las mancuernas por el mismo arco.'],
  ['La flexión de los codos no cambia: no es un press.',
   'Recorrido cómodo, sin forzar el hombro.'],
  ['Bajar demasiado y forzar el hombro.', 'Convertirlo en un press doblando los codos.'])

g('Cruce de poleas',
  ['Coloca las poleas en la parte alta y agarra un asa con cada mano.',
   'Da un paso adelante, con un pie delante del otro y el tronco ligeramente inclinado.'],
  ['Con los codos ligeramente flexionados, junta las manos delante del pecho en un arco.',
   'Vuelve de forma controlada hasta notar estiramiento en el pecho.'],
  ['El movimiento es de abrazo, con los codos fijos.'],
  ['Tirar con los brazos doblando los codos.', 'Dejar que las poleas tiren de ti hacia atrás.'])

g('Fondos en paralelas',
  ['Sujétate en las paralelas con los brazos estirados y los hombros lejos de las orejas.'],
  ['Baja flexionando los codos con el tronco ligeramente inclinado hacia delante.',
   'Desciende hasta donde puedas sin molestia en los hombros.',
   'Sube empujando hasta estirar los brazos.'],
  ['Hombros abajo, alejados de las orejas.',
   'Bajada controlada.'],
  ['Bajar en exceso con los hombros hacia delante.', 'Balancear las piernas.'],
  'Si sientes molestias en los hombros, reduce el recorrido o usa la máquina asistida.')

g('Flexiones',
  ['Apoya las manos en el suelo algo más abiertas que los hombros.',
   'Estira las piernas: el cuerpo forma una línea recta de la cabeza a los talones.'],
  ['Baja el pecho hacia el suelo flexionando los codos.',
   'Empuja el suelo hasta estirar los brazos.'],
  ['Abdomen y glúteos tensos: el cuerpo no se dobla.',
   'Codos ligeramente cerrados respecto al tronco.'],
  ['Dejar caer la cadera.', 'Hacer medio recorrido.'],
  'Si aún no puedes hacerlas completas, apoya las manos en un banco o las rodillas en el suelo.')

# --- Espalda -----------------------------------------------------------------
g('Dominadas',
  ['Cuélgate de la barra con las palmas hacia delante, algo más abiertas que los hombros.'],
  ['Baja los hombros alejándolos de las orejas.',
   'Tira llevando los codos hacia abajo hasta que la barbilla supere la barra.',
   'Baja de forma controlada hasta estirar los brazos.'],
  ['Pecho hacia la barra.', 'Sin balanceo.'],
  ['Hacer medio recorrido.', 'Balancearse o dar patadas para subir.'],
  'Si aún no puedes hacerlas, usa banda elástica, máquina asistida o jalón al pecho.')

g('Dominadas supinas',
  ['Cuélgate de la barra con las palmas hacia ti, a la anchura de los hombros.'],
  ['Baja los hombros alejándolos de las orejas.',
   'Tira hasta que la barbilla supere la barra.',
   'Baja de forma controlada hasta estirar los brazos.'],
  ['Codos hacia abajo y pegados al cuerpo.'],
  ['Balancearse.', 'No estirar los brazos abajo.'])

g('Jalón al pecho',
  ['Ajusta la almohadilla para que fije los muslos.',
   'Agarra la barra algo más abierto que los hombros y siéntate.'],
  ['Inclina ligeramente el tronco hacia atrás.',
   'Tira de la barra hacia la parte alta del pecho llevando los codos hacia abajo.',
   'Vuelve de forma controlada hasta estirar los brazos.'],
  ['El movimiento empieza bajando los hombros.', 'Pecho hacia la barra.'],
  ['Echarse muy atrás para tirar con el peso del cuerpo.',
   'Llevar la barra por detrás de la nuca.'])

g('Remo con barra',
  ['De pie, con la barra en las manos algo más abierta que los hombros.',
   'Flexiona un poco las rodillas e inclina el tronco llevando la cadera hacia atrás, con la espalda neutra.'],
  ['Tira de la barra hacia la parte baja del pecho o el abdomen, llevando los codos hacia atrás.',
   'Junta las escápulas arriba.',
   'Baja de forma controlada.'],
  ['El tronco no sube ni baja durante la serie.', 'Espalda neutra.'],
  ['Dar tirones con la espalda.', 'Redondear la zona lumbar.'])

g('Remo con mancuerna a una mano',
  ['Apoya una mano y la rodilla del mismo lado en un banco.',
   'Con la otra mano sujeta la mancuerna, brazo estirado y espalda neutra.'],
  ['Tira de la mancuerna hacia la cadera llevando el codo hacia atrás.',
   'Baja de forma controlada hasta estirar el brazo.',
   'Completa la serie y cambia de lado.'],
  ['El tronco no gira.', 'Codo cerca del cuerpo.'],
  ['Girar el tronco para subir el peso.', 'Tirar con el bíceps en vez de con la espalda.'])

g('Remo en polea baja',
  ['Siéntate con los pies apoyados y las rodillas ligeramente flexionadas.',
   'Agarra el asa con los brazos estirados y el tronco erguido.'],
  ['Tira del asa hacia el abdomen llevando los codos hacia atrás.',
   'Junta las escápulas.',
   'Vuelve de forma controlada estirando los brazos.'],
  ['El tronco apenas se mueve.', 'Pecho alto.'],
  ['Balancear el tronco adelante y atrás.', 'Encoger los hombros.'])

g('Remo en máquina',
  ['Ajusta el asiento para que las asas queden a la altura de la parte baja del pecho.',
   'Apoya el pecho en la almohadilla.'],
  ['Tira de las asas llevando los codos hacia atrás.',
   'Junta las escápulas.',
   'Vuelve de forma controlada.'],
  ['Pecho siempre apoyado.'],
  ['Separar el pecho de la almohadilla para dar impulso.'])

g('Pullover con mancuerna',
  ['Túmbate en un banco sujetando una mancuerna con ambas manos sobre el pecho.',
   'Codos ligeramente flexionados.'],
  ['Lleva la mancuerna hacia atrás por encima de la cabeza en arco.',
   'Baja hasta notar estiramiento cómodo.',
   'Vuelve por el mismo arco hasta encima del pecho.'],
  ['Los codos no cambian su flexión.'],
  ['Bajar en exceso y forzar el hombro.', 'Arquear mucho la espalda.'])

# --- Hombros y trapecio ------------------------------------------------------
g('Press militar con barra',
  ['De pie, con la barra en el rack a la altura de los hombros.',
   'Agárrala algo más abierto que los hombros y apóyala sobre la parte delantera de los hombros.',
   'Pies a la anchura de las caderas.'],
  ['Tensa abdomen y glúteos.',
   'Empuja la barra hacia arriba, apartando un poco la cabeza para que pase.',
   'Termina con los brazos estirados y la barra sobre la cabeza.',
   'Baja de forma controlada hasta los hombros.'],
  ['Cuerpo firme: no te eches hacia atrás.', 'Muñecas sobre los codos.'],
  ['Arquear la zona lumbar.', 'Empujar la barra hacia delante en vez de hacia arriba.'])

g('Press de hombros con mancuernas',
  ['Siéntate en un banco con respaldo vertical o casi vertical.',
   'Sube las mancuernas a la altura de los hombros.'],
  ['Empuja las mancuernas hacia arriba hasta casi estirar los brazos.',
   'Baja de forma controlada hasta la altura de los hombros.'],
  ['Espalda apoyada.', 'Muñecas sobre los codos.'],
  ['Arquear la zona lumbar.', 'Bajar sin control.'])

g('Elevaciones laterales con mancuernas',
  ['De pie, con una mancuerna en cada mano a los lados y los codos ligeramente flexionados.'],
  ['Eleva los brazos hacia los lados hasta la altura de los hombros.',
   'Baja de forma controlada.'],
  ['Sube con los codos, no con las manos.', 'Hombros lejos de las orejas.'],
  ['Balancear el cuerpo para subir.', 'Subir por encima de los hombros encogiendo el trapecio.'])

g('Pájaros con mancuernas',
  ['Inclina el tronco hacia delante con la espalda neutra y una mancuerna en cada mano.',
   'Codos ligeramente flexionados.'],
  ['Abre los brazos hacia los lados hasta la altura del tronco.',
   'Baja de forma controlada.'],
  ['Movimiento lento: el peso debe ser ligero.'],
  ['Dar impulso con el tronco.', 'Juntar las escápulas en exceso (pasa a ser un remo).'])

g('Face pull en polea',
  ['Coloca la polea a la altura de la cara con una cuerda.',
   'Agarra la cuerda con las palmas hacia abajo y da un paso atrás.'],
  ['Tira de la cuerda hacia la cara separando las manos.',
   'Lleva los codos hacia atrás y hacia fuera, a la altura de los hombros.',
   'Vuelve de forma controlada.'],
  ['Pecho alto y tronco quieto.'],
  ['Inclinarse hacia atrás para tirar.', 'Usar demasiado peso.'])

g('Encogimientos con mancuernas',
  ['De pie, con una mancuerna en cada mano a los lados.'],
  ['Eleva los hombros hacia las orejas.',
   'Mantén un instante arriba.',
   'Baja de forma controlada.'],
  ['Movimiento vertical: sube y baja.'],
  ['Hacer círculos con los hombros.', 'Doblar los codos.'])

# --- Brazos ------------------------------------------------------------------
g('Curl con barra',
  ['De pie, con la barra agarrada con las palmas hacia delante a la anchura de los hombros.'],
  ['Flexiona los codos subiendo la barra hacia los hombros.',
   'Baja de forma controlada hasta estirar los brazos.'],
  ['Codos pegados a los costados y quietos.', 'Tronco firme.'],
  ['Balancear el cuerpo para subir.', 'Adelantar los codos.'])

g('Curl con mancuernas',
  ['De pie, con una mancuerna en cada mano y los brazos estirados a los lados.'],
  ['Flexiona los codos girando las palmas hacia arriba mientras subes.',
   'Baja de forma controlada.'],
  ['Codos quietos junto al cuerpo.'],
  ['Balancearse.', 'Bajar sin control.'])

g('Curl martillo',
  ['De pie, con una mancuerna en cada mano y las palmas enfrentadas.'],
  ['Flexiona los codos manteniendo las palmas enfrentadas.',
   'Baja de forma controlada.'],
  ['Codos quietos junto al cuerpo.'],
  ['Balancear el cuerpo.', 'Mover los codos hacia delante.'])

g('Curl en polea',
  ['Coloca la polea abajo con una barra recta o en V.',
   'De pie frente a la polea, con los brazos estirados.'],
  ['Flexiona los codos subiendo la barra hacia los hombros.',
   'Baja de forma controlada.'],
  ['Codos quietos junto al cuerpo.'],
  ['Inclinarse hacia atrás.'])

g('Extensión de tríceps en polea con cuerda',
  ['Coloca la polea arriba con una cuerda.',
   'Agárrala con los codos pegados a los costados y los antebrazos a la altura del pecho.'],
  ['Extiende los codos llevando la cuerda hacia abajo y separando las manos al final.',
   'Vuelve de forma controlada hasta la altura del pecho.'],
  ['Solo se mueven los antebrazos.', 'Codos pegados al cuerpo.'],
  ['Mover los hombros para empujar.', 'Inclinarse sobre la cuerda.'])

g('Press francés con barra Z',
  ['Túmbate en un banco con la barra Z sobre el pecho, brazos estirados.'],
  ['Flexiona los codos bajando la barra hacia la frente o justo por detrás de la cabeza.',
   'Extiende los codos para volver arriba.'],
  ['Los codos apuntan al techo y apenas se mueven.'],
  ['Abrir los codos.', 'Bajar sin control hacia la cara.'],
  'Usa un peso que puedas controlar: la barra pasa cerca de la cabeza.')

g('Extensión de tríceps sobre la cabeza con mancuerna',
  ['Sentado o de pie, sujeta una mancuerna con ambas manos sobre la cabeza, brazos estirados.'],
  ['Flexiona los codos bajando la mancuerna por detrás de la cabeza.',
   'Extiende los codos para volver arriba.'],
  ['Codos cerca de la cabeza, apuntando hacia arriba.', 'Abdomen tenso.'],
  ['Abrir los codos.', 'Arquear la zona lumbar.'])

g('Press de banca con agarre cerrado',
  ['Túmbate en el banco y agarra la barra a la anchura de los hombros.',
   'Junta las escápulas y apoya los pies.'],
  ['Baja la barra a la parte baja del pecho con los codos pegados al cuerpo.',
   'Empuja hasta estirar los brazos.'],
  ['Codos cerca del tronco.', 'Muñecas rectas.'],
  ['Agarrar demasiado cerrado y forzar las muñecas.', 'Rebotar en el pecho.'],
  BAR_SAFETY)

# --- Core y otros ------------------------------------------------------------
g('Plancha',
  ['Apoya los antebrazos en el suelo con los codos bajo los hombros.',
   'Estira las piernas apoyando las puntas de los pies.'],
  ['Mantén el cuerpo en línea recta de la cabeza a los talones.',
   'Respira con normalidad durante todo el tiempo.'],
  ['Abdomen y glúteos tensos.', 'Mirada al suelo.'],
  ['Dejar caer la cadera.', 'Subir demasiado la cadera.', 'Contener la respiración.'])

g('Plancha lateral',
  ['Túmbate de lado con el antebrazo apoyado bajo el hombro y las piernas estiradas.'],
  ['Eleva la cadera hasta alinear cabeza, cadera y pies.',
   'Mantén la posición respirando con normalidad.',
   'Repite del otro lado.'],
  ['Cadera alta y cuerpo recto.'],
  ['Dejar caer la cadera.', 'Girar el tronco hacia el suelo.'])

g('Crunch abdominal',
  ['Túmbate boca arriba con las rodillas flexionadas y los pies apoyados.',
   'Coloca las manos a los lados de la cabeza o cruzadas sobre el pecho.'],
  ['Eleva los hombros del suelo flexionando el tronco.',
   'Baja de forma controlada.'],
  ['El movimiento es corto: no hace falta sentarse.'],
  ['Tirar del cuello con las manos.', 'Dar impulso.'])

g('Elevación de piernas colgado',
  ['Cuélgate de la barra con los brazos estirados.'],
  ['Eleva las piernas hacia delante, rectas o con las rodillas flexionadas.',
   'Baja de forma controlada sin balancearte.'],
  ['Intenta inclinar la pelvis hacia arriba al final.'],
  ['Balancearse para subir.', 'Dejar caer las piernas.'],
  'Si te cuesta, empieza llevando las rodillas al pecho.')

g('Pallof press en polea',
  ['Coloca la polea a la altura del pecho y ponte de lado respecto a ella.',
   'Sujeta el asa con ambas manos pegada al pecho, pies a la anchura de las caderas.'],
  ['Estira los brazos al frente sin dejar que la polea gire tu cuerpo.',
   'Mantén un instante y vuelve al pecho.',
   'Repite del otro lado.'],
  ['El tronco no gira: ese es el ejercicio.'],
  ['Girar el tronco hacia la polea.', 'Usar demasiado peso.'])

g('Paseo del granjero',
  ['Coge una mancuerna pesada en cada mano con la espalda neutra, como en un peso muerto.'],
  ['Camina con pasos cortos y firmes manteniendo el cuerpo erguido.',
   'Al terminar, deja las mancuernas en el suelo con la espalda neutra.'],
  ['Hombros abajo y atrás.', 'Abdomen tenso.'],
  ['Inclinarse hacia un lado.', 'Encorvar la espalda.'])

g('Remo invertido',
  ['Coloca una barra a la altura de la cintura en un rack o máquina Smith.',
   'Túmbate debajo, agárrala algo más abierto que los hombros y apoya los talones con el cuerpo recto.'],
  ['Tira del pecho hacia la barra llevando los codos hacia atrás.',
   'Baja de forma controlada hasta estirar los brazos.'],
  ['El cuerpo se mantiene recto como en una plancha.'],
  ['Dejar caer la cadera.'],
  'Cuanto más vertical esté el cuerpo, más fácil; ajusta la altura de la barra.')
