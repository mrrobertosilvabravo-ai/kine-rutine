-- =====================================================================
--  Prototipo: app de entrenamiento kinésico
--  Script 2 de 2: catálogo básico de ejercicios.
--  Ejecútalo después del script 1. La kinesióloga puede agregar más
--  ejercicios desde el editor de rutinas.
-- =====================================================================

insert into public.ejercicios (nombre, grupo_muscular) values
  ('Sentadilla',                                'Piernas'),
  ('Sentadilla búlgara',                        'Piernas'),
  ('Prensa de piernas',                         'Piernas'),
  ('Estocada',                                  'Piernas'),
  ('Subida al cajón (step-up)',                 'Piernas'),
  ('Extensión de rodilla en máquina',           'Piernas'),
  ('Curl femoral',                              'Piernas'),
  ('Peso muerto rumano',                        'Piernas'),
  ('Elevación de talones',                      'Piernas'),
  ('Puente de glúteos',                         'Glúteos'),
  ('Hip thrust',                                'Glúteos'),
  ('Abducción de cadera con banda',             'Glúteos'),
  ('Almeja (clamshell) con banda',              'Glúteos'),
  ('Press de banca',                            'Pecho'),
  ('Flexiones de brazos',                       'Pecho'),
  ('Remo con mancuerna',                        'Espalda'),
  ('Jalón al pecho',                            'Espalda'),
  ('Remo en polea baja',                        'Espalda'),
  ('Press militar con mancuernas',              'Hombros'),
  ('Elevaciones laterales',                     'Hombros'),
  ('Face pull',                                 'Hombros'),
  ('Rotación externa de hombro con banda',      'Hombros'),
  ('Rotación interna de hombro con banda',      'Hombros'),
  ('Curl de bíceps',                            'Brazos'),
  ('Extensión de tríceps en polea',             'Brazos'),
  ('Plancha frontal',                           'Core'),
  ('Plancha lateral',                           'Core'),
  ('Bird dog',                                  'Core'),
  ('Dead bug',                                  'Core'),
  ('Pallof press',                              'Core'),
  ('Equilibrio en un pie',                      'Equilibrio'),
  ('Equilibrio en superficie inestable',        'Equilibrio')
on conflict do nothing;
