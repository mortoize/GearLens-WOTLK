# Datos compartidos y memoria

InspectData lee equipo y talentos una vez a través de la cola compartida. GearLens utiliza la instantánea para calcular un resultado vinculado a su versión de impresión y fórmula. Una nueva instantánea, reporte de profesión relevante o versión modelo puede requerir un nuevo cálculo. Mirar una puntuación no cambia el horario de inspección.

Se pueden guardar instantáneas y resultados elegibles en InspectData. Los datos de un grupo de invitados son temporales, y los datos de un extraño se limitan a la vista actual. GearLens no mantiene ninguna segunda base de datos de gremio persistente. GRM puede mostrar la puntuación almacenada por separado de la nota GS. PlayerAlias puede leer la puntuación existente para nuevos mensajes de chat.

GearLens decodifica los datos del artículo sobre la demanda y trabaja con caches atados. Consejos y ranking son datos de trabajo, no guardan historia del artículo. La estadística de almacenamiento empaquetada en /ec > InspectData mide la carga útil del archivo. No incluye toda la memoria utilizada por registros decodificados, datos de elementos o marcos de interfaz.
