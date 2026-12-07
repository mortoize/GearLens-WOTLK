# Inspecter et snapshot status

Dans Inspect, GearLens utilise la classe, l'équipement et les talents actifs de l'autre personnage. Un chasseur Précision est évalué en tant que MM une fois que les spécifications sont connues.  Tandis que les talents sont chargés, les profils utilisables de la classe cible peuvent montrer des estimations basées sur les talents d'équipement et de référence disponibles. Des conseils de gemme basés sur un capuchon personnel attendent un contexte validé.

U signifie un instantané validé de cette session, C signifie un instantané en cache avec son horodatage original, et M signifie pas d'instantané utilisable. U décrit le moment du contrôle. Un personnage peut changer de vitesse après. Un résultat mis en cache ne devient pas courant simplement parce qu'un tooltip s'ouvre.

InspectData possède la file d'attente de requête. L'inspection manuelle est prioritaire. Un tooltip de lecteur visible peut demander le caractère affiché quand il est admissible. La portée, le combat, les données d'éléments non disponibles et les talents incomplets peuvent retarder le résultat.  Laissez l'Inspecteur natif compléter avant de vérifier le nouveau score.
