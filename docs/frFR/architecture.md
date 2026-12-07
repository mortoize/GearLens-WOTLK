# Données et mémoire partagées

InspectData lit les équipements et les talents une fois dans la file d'attente partagée. GearLens utilise l'instantané pour calculer un résultat lié à son empreinte digitale et à sa version de formule. Un nouveau cliché, un rapport professionnel pertinent ou une version de modèle peuvent nécessiter un nouveau calcul.  Regarder un score ne change pas l'horodatage d'inspection.

Les instantanés de guilde et les résultats éligibles peuvent être enregistrés dans InspectData. Les données d'un invité de groupe sont temporaires, et les données d'un étranger affichées sont limitées à la vue actuelle. GearLens ne conserve aucune seconde base de données de guild persistante. GRM peut afficher la partition enregistrée séparément de la note GS. PlayerAlias peut lire la partition existante pour les nouveaux messages de chat.

GearLens décode les données d'éléments à la demande et fonctionne avec des caches délimités. Les conseils et le classement sont des données de travail, pas l'historique des éléments enregistrés. La statistique de stockage emballée dans /ec > InspectData mesure la charge utile des archives. Il ne comprend pas toutes les mémoires utilisées par les enregistrements décodés, les données d'éléments ou les cadres d'interface.
