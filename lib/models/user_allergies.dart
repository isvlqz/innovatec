import 'package:flutter/material.dart';

class UserAllergies {

  static const Map<String, List<String>> categories = {
    '🌾 Cereales y Gluten': ['Gluten (Trigo)', 'Avena', 'Cebada', 'Centeno', 'Espelta', 'Kamut', 'Triticale'],
    '🥛 Lácteos': ['Leche de Vaca', 'Leche de Cabra', 'Leche de Oveja', 'Lactosa', 'Caseína', 'Suero de Leche'],
    '🥚 Huevo': ['Huevo de Gallina', 'Huevo de Pato', 'Huevo de Codorniz', 'Clara de Huevo', 'Yema de Huevo'],
    '🥜 Frutos Secos': ['Cacahuete', 'Almendra', 'Avellana', 'Nuez', 'Nuez de Anacardo', 'Pistacho', 'Nuez de Macadamia', 'Nuez de Brasil', 'Nuez de Pecán', 'Piñón', 'Castaña', 'Nuez de Queenslandia'],
    '🫘 Legumbres': ['Soja', 'Altramuces', 'Lentejas', 'Guisantes', 'Garbanzos', 'Habas', 'Judías'],
    '🐟 Pescados': ['Pescado (General)', 'Anchoa / Boquerón', 'Atún', 'Salmón', 'Bacalao', 'Merluza', 'Sardina', 'Trucha', 'Lubina', 'Dorada', 'Pez Espada', 'Halibut', 'Tilapia'],
    '🦐 Mariscos y Moluscos': ['Crustáceos (General)', 'Gamba / Langostino', 'Langosta', 'Cangrejo', 'Bogavante', 'Percebes', 'Moluscos (General)', 'Mejillón', 'Ostra', 'Almeja', 'Calamar', 'Pulpo', 'Sepia', 'Caracol', 'Berberecho', 'Vieira'],
    '🌿 Especias y Condimentos': ['Mostaza', 'Sésamo / Ajonjolí', 'Apio', 'Anís', 'Cilantro', 'Comino', 'Fenogreco', 'Pimienta Negra', 'Pimentón / Paprika', 'Curry', 'Cúrcuma', 'Nuez Moscada', 'Canela', 'Clavo', 'Cardamomo', 'Azafrán'],
    '🍎 Frutas': ['Látex-Fruta (Plátano)', 'Látex-Fruta (Aguacate)', 'Látex-Fruta (Kiwi)', 'Melocotón / Durazno', 'Manzana', 'Fresa / Frutilla', 'Cereza', 'Ciruela', 'Mango', 'Piña / Ananá', 'Papaya', 'Sandía', 'Melón', 'Higo', 'Litchi'],
    '🥦 Verduras': ['Apio', 'Zanahoria', 'Tomate', 'Pimiento', 'Berenjena', 'Espinaca', 'Lechuga', 'Col / Repollo', 'Ajo', 'Cebolla', 'Puerro', 'Remolacha', 'Calabaza', 'Pepino', 'Alcachofa'],
    '🌻 Semillas': ['Sésamo / Ajonjolí', 'Semilla de Girasol', 'Semilla de Amapola', 'Semilla de Chía', 'Semilla de Lino', 'Semilla de Cáñamo', 'Semilla de Calabaza'],
    '🍄 Hongos y Levaduras': ['Levadura', 'Levadura de Cerveza', 'Setas / Champiñones', 'Moho (Penicillium)'],
    '🧪 Aditivos y Conservantes': ['Sulfitos / Dióxido de Azufre', 'Glutamato Monosódico (MSG)', 'Tartrazina (E102)', 'Carmín / Cochinilla (E120)', 'Benzoatos (E210-213)', 'Nitritos / Nitratos (E249-252)', 'BHA / BHT (E320-321)', 'Carragenanos (E407)', 'Ácido Sórbico (E200)', 'Aspartamo (E951)', 'Sacarina (E954)'],
    '🍫 Otros Alimentos': ['Cacao / Chocolate', 'Café', 'Té', 'Alcohol (Etanol)', 'Cerveza (Lúpulo)', 'Vino (Taninos)', 'Miel', 'Polen / Propóleo', 'Gelatina (Animal)', 'Carne de Cerdo', 'Carne de Res / Vacuno', 'Carne de Pollo', 'Carne de Cordero', 'Maíz', 'Arroz', 'Quinoa', 'Trigo Sarraceno / Alforfón'],
  };

  static List<String> get commonAllergens =>
      categories.values.expand((list) => list).toSet().toList()..sort();

  static const Map<String, List<String>> allergenKeywords = {
    'Gluten (Trigo)': ['gluten', 'trigo', 'wheat', 'farro', 'triticale', 'harina', 'sémola', 'salvado', 'germen de trigo', 'almidón de trigo'],
    'Avena': ['avena', 'oat', 'oats', 'rolled oats', 'avena integral'],
    'Cebada': ['cebada', 'barley', 'malta', 'malt', 'extracto de malta'],
    'Centeno': ['centeno', 'rye'],
    'Espelta': ['espelta', 'spelt', 'dinkel'],
    'Kamut': ['kamut', 'khorasan'],
    'Triticale': ['triticale'],
    'Leche de Vaca': ['leche', 'milk', 'lácteos', 'dairy', 'crema', 'cream', 'mantequilla', 'butter', 'queso', 'cheese', 'yogur', 'yogurt', 'nata', 'requesón', 'ricotta', 'ghee', 'lactosuero'],
    'Leche de Cabra': ['leche de cabra', 'goat milk', 'queso de cabra'],
    'Leche de Oveja': ['leche de oveja', 'sheep milk', 'manchego', 'roquefort'],
    'Lactosa': ['lactosa', 'lactose', 'suero de leche', 'whey'],
    'Caseína': ['caseína', 'casein', 'caseinato', 'caseinate'],
    'Suero de Leche': ['suero', 'whey', 'proteína de suero', 'whey protein'],
    'Huevo de Gallina': ['huevo', 'egg', 'ovo', 'albúmina', 'albumin', 'mayonesa', 'mayonnaise', 'ovoproducto', 'lecitina de huevo', 'egg lecithin', 'lisozima'],
    'Huevo de Pato': ['huevo de pato', 'duck egg'],
    'Huevo de Codorniz': ['huevo de codorniz', 'quail egg'],
    'Clara de Huevo': ['clara', 'egg white', 'albúmina'],
    'Yema de Huevo': ['yema', 'egg yolk'],
    'Cacahuete': ['cacahuete', 'cacahuate', 'maní', 'peanut', 'groundnut', 'mantequilla de cacahuete', 'peanut butter', 'arachide'],
    'Almendra': ['almendra', 'almond', 'marcona', 'leche de almendra', 'almond milk'],
    'Avellana': ['avellana', 'hazelnut', 'praline', 'nutella', 'gianduja'],
    'Nuez': ['nuez', 'walnut', 'nogal'],
    'Nuez de Anacardo': ['anacardo', 'cashew', 'cajú'],
    'Pistacho': ['pistacho', 'pistachio'],
    'Nuez de Macadamia': ['macadamia'],
    'Nuez de Brasil': ['nuez de brasil', 'brazil nut', 'castaña de pará'],
    'Nuez de Pecán': ['pecán', 'pecan'],
    'Piñón': ['piñón', 'pine nut', 'pignoli'],
    'Castaña': ['castaña', 'chestnut', 'marron'],
    'Nuez de Queenslandia': ['queenslandia', 'bunya nut'],
    'Soja': ['soja', 'soya', 'soy', 'tofu', 'miso', 'edamame', 'tempeh', 'tamari', 'lecitina de soja', 'soy lecithin', 'proteína de soja', 'aceite de soja'],
    'Altramuces': ['altramuz', 'altramuces', 'lupin', 'lupine', 'harina de altramuces'],
    'Lentejas': ['lenteja', 'lentil'],
    'Guisantes': ['guisante', 'pea', 'arveja', 'chícharo', 'proteína de guisante'],
    'Garbanzos': ['garbanzo', 'chickpea', 'hummus'],
    'Habas': ['haba', 'fava bean', 'broad bean'],
    'Judías': ['judía', 'alubia', 'bean', 'frijol', 'kidney bean'],
    'Pescado (General)': ['pescado', 'fish', 'pez', 'filetes de pescado', 'caldo de pescado', 'fish stock', 'salsa de pescado', 'fish sauce'],
    'Anchoa / Boquerón': ['anchoa', 'boquerón', 'anchovy', 'anchovis', 'pasta de anchoa'],
    'Atún': ['atún', 'tuna', 'bonito'],
    'Salmón': ['salmón', 'salmon'],
    'Bacalao': ['bacalao', 'cod', 'abadejo'],
    'Merluza': ['merluza', 'hake'],
    'Sardina': ['sardina', 'sardine'],
    'Trucha': ['trucha', 'trout'],
    'Lubina': ['lubina', 'sea bass'],
    'Dorada': ['dorada', 'sea bream', 'daurade'],
    'Pez Espada': ['pez espada', 'swordfish'],
    'Halibut': ['halibut', 'fletán'],
    'Tilapia': ['tilapia'],
    'Crustáceos (General)': ['crustáceo', 'crustacean', 'marisco', 'shellfish'],
    'Gamba / Langostino': ['gamba', 'langostino', 'shrimp', 'prawn', 'camarón'],
    'Langosta': ['langosta', 'lobster'],
    'Cangrejo': ['cangrejo', 'crab', 'surimi', 'palito de cangrejo'],
    'Bogavante': ['bogavante', 'homard', 'clawed lobster'],
    'Percebes': ['percebe', 'barnacle'],
    'Moluscos (General)': ['molusco', 'mollusc', 'mollusk'],
    'Mejillón': ['mejillón', 'mussel', 'moule'],
    'Ostra': ['ostra', 'oyster', 'huître'],
    'Almeja': ['almeja', 'clam', 'vongole'],
    'Calamar': ['calamar', 'squid', 'calamari'],
    'Pulpo': ['pulpo', 'octopus'],
    'Sepia': ['sepia', 'cuttlefish'],
    'Caracol': ['caracol', 'snail', 'escargot'],
    'Berberecho': ['berberecho', 'cockle'],
    'Vieira': ['vieira', 'scallop', 'saint-jacques'],
    'Mostaza': ['mostaza', 'mustard', 'moutarde', 'semilla de mostaza', 'harina de mostaza'],
    'Sésamo / Ajonjolí': ['sésamo', 'ajonjolí', 'sesame', 'tahini', 'tahina', 'aceite de sésamo'],
    'Apio': ['apio', 'celery', 'céleri', 'semilla de apio', 'sal de apio'],
    'Anís': ['anís', 'anise', 'anis estrellado', 'star anise'],
    'Cilantro': ['cilantro', 'coriander', 'culantro'],
    'Comino': ['comino', 'cumin'],
    'Fenogreco': ['fenogreco', 'fenugreek', 'alholva'],
    'Pimienta Negra': ['pimienta', 'pepper', 'black pepper'],
    'Pimentón / Paprika': ['pimentón', 'paprika', 'ají molido'],
    'Curry': ['curry', 'curri'],
    'Cúrcuma': ['cúrcuma', 'turmeric', 'turmérico'],
    'Nuez Moscada': ['nuez moscada', 'nutmeg'],
    'Canela': ['canela', 'cinnamon'],
    'Clavo': ['clavo', 'clove'],
    'Cardamomo': ['cardamomo', 'cardamom'],
    'Azafrán': ['azafrán', 'saffron'],
    'Látex-Fruta (Plátano)': ['plátano', 'banana', 'látex'],
    'Látex-Fruta (Aguacate)': ['aguacate', 'avocado', 'palta'],
    'Látex-Fruta (Kiwi)': ['kiwi'],
    'Melocotón / Durazno': ['melocotón', 'durazno', 'peach', 'nectarina'],
    'Manzana': ['manzana', 'apple', 'sidra', 'cider'],
    'Fresa / Frutilla': ['fresa', 'frutilla', 'strawberry', 'fraise'],
    'Cereza': ['cereza', 'cherry'],
    'Ciruela': ['ciruela', 'plum', 'prune'],
    'Mango': ['mango'],
    'Piña / Ananá': ['piña', 'ananá', 'pineapple', 'ananas', 'bromelaína'],
    'Papaya': ['papaya', 'papaína'],
    'Sandía': ['sandía', 'watermelon'],
    'Melón': ['melón', 'melon'],
    'Higo': ['higo', 'fig'],
    'Litchi': ['litchi', 'lychee'],
    'Zanahoria': ['zanahoria', 'carrot'],
    'Tomate': ['tomate', 'tomato', 'jitomate', 'concentrado de tomate', 'ketchup'],
    'Pimiento': ['pimiento', 'bell pepper', 'capsicum'],
    'Berenjena': ['berenjena', 'eggplant', 'aubergine'],
    'Espinaca': ['espinaca', 'spinach'],
    'Lechuga': ['lechuga', 'lettuce'],
    'Col / Repollo': ['col', 'repollo', 'cabbage', 'chou'],
    'Ajo': ['ajo', 'garlic', 'ail'],
    'Cebolla': ['cebolla', 'onion', 'oignon', 'chalota', 'shallot'],
    'Puerro': ['puerro', 'leek', 'poireau'],
    'Remolacha': ['remolacha', 'beetroot', 'beet'],
    'Calabaza': ['calabaza', 'pumpkin', 'squash', 'zucchini', 'calabacín'],
    'Pepino': ['pepino', 'cucumber'],
    'Alcachofa': ['alcachofa', 'artichoke', 'artichaut'],
    'Semilla de Girasol': ['girasol', 'sunflower', 'aceite de girasol'],
    'Semilla de Amapola': ['amapola', 'poppy seed'],
    'Semilla de Chía': ['chía', 'chia'],
    'Semilla de Lino': ['lino', 'flaxseed', 'linaza'],
    'Semilla de Cáñamo': ['cáñamo', 'hemp', 'hemp seed'],
    'Semilla de Calabaza': ['pepita', 'pumpkin seed'],
    'Levadura': ['levadura', 'yeast', 'extracto de levadura', 'autolisado de levadura'],
    'Levadura de Cerveza': ['levadura de cerveza', "brewer's yeast"],
    'Setas / Champiñones': ['seta', 'champiñón', 'mushroom', 'shiitake', 'portobello'],
    'Moho (Penicillium)': ['penicillium', 'roquefort', 'gorgonzola', 'brie', 'camembert'],
    'Sulfitos / Dióxido de Azufre': ['sulfito', 'sulfite', 'sulphite', 'dióxido de azufre', 'sulfur dioxide', 'e220', 'e221', 'e222', 'e223', 'e224', 'e225', 'e226', 'e227', 'e228'],
    'Glutamato Monosódico (MSG)': ['glutamato', 'msg', 'monosodium glutamate', 'e621', 'ajinomoto'],
    'Tartrazina (E102)': ['tartrazina', 'tartrazine', 'e102', 'fd&c yellow 5'],
    'Carmín / Cochinilla (E120)': ['carmín', 'carmine', 'cochinilla', 'e120', 'rojo cochinilla'],
    'Benzoatos (E210-213)': ['benzoato', 'benzoate', 'ácido benzoico', 'e210', 'e211', 'e212', 'e213'],
    'Nitritos / Nitratos (E249-252)': ['nitrito', 'nitrate', 'nitrite', 'e249', 'e250', 'e251', 'e252'],
    'BHA / BHT (E320-321)': ['bha', 'bht', 'butilhidroxianisol', 'butilhidroxitolueno', 'e320', 'e321'],
    'Carragenanos (E407)': ['carragenano', 'carrageenan', 'e407'],
    'Ácido Sórbico (E200)': ['ácido sórbico', 'sorbic acid', 'sorbato', 'sorbate', 'e200', 'e201', 'e202', 'e203'],
    'Aspartamo (E951)': ['aspartamo', 'aspartame', 'e951', 'nutrasweet', 'equal'],
    'Sacarina (E954)': ['sacarina', 'saccharin', 'e954'],
    'Cacao / Chocolate': ['cacao', 'cocoa', 'chocolate', 'manteca de cacao', 'cocoa butter', 'teobromina'],
    'Café': ['café', 'coffee', 'cafeína', 'caffeine', 'espresso', 'extracto de café'],
    'Té': ['té', 'tea', 'matcha', 'teína'],
    'Alcohol (Etanol)': ['alcohol', 'etanol', 'ethanol', 'vino', 'wine', 'cerveza', 'beer', 'licor', 'spirits'],
    'Cerveza (Lúpulo)': ['lúpulo', 'hops', 'cerveza'],
    'Vino (Taninos)': ['tanino', 'tannin', 'vino', 'wine'],
    'Miel': ['miel', 'honey', 'propóleo', 'propolis', 'jalea real', 'royal jelly'],
    'Polen / Propóleo': ['polen', 'pollen', 'propóleo', 'propolis'],
    'Gelatina (Animal)': ['gelatina', 'gelatin', 'gelatine', 'colágeno', 'collagen', 'agar'],
    'Carne de Cerdo': ['cerdo', 'pork', 'jamón', 'ham', 'bacon', 'tocino', 'lardo', 'salami', 'chorizo', 'mortadela'],
    'Carne de Res / Vacuno': ['ternera', 'res', 'vacuno', 'beef', 'veal', 'buey'],
    'Carne de Pollo': ['pollo', 'chicken', 'gallina', 'poulette'],
    'Carne de Cordero': ['cordero', 'lamb', 'oveja', 'mutton'],
    'Maíz': ['maíz', 'corn', 'maicena', 'cornstarch', 'jarabe de maíz', 'corn syrup', 'dextrose', 'dextrosa', 'fécula de maíz', 'polenta'],
    'Arroz': ['arroz', 'rice', 'harina de arroz', 'rice flour', 'almidón de arroz'],
    'Quinoa': ['quinoa', 'quinua'],
    'Trigo Sarraceno / Alforfón': ['trigo sarraceno', 'alforfón', 'buckwheat', 'sarrasin'],
  };
}

class AllergySettings {
  final List<String> selectedAllergies;
  final bool enableStrictMode;
  final bool enableTraceWarnings;

  AllergySettings({
    required this.selectedAllergies,
    this.enableStrictMode = false,
    this.enableTraceWarnings = true,
  });

  Map<String, dynamic> toJson() => {
        'selectedAllergies': selectedAllergies,
        'enableStrictMode': enableStrictMode,
        'enableTraceWarnings': enableTraceWarnings,
      };

  factory AllergySettings.fromJson(Map<String, dynamic> json) =>
      AllergySettings(
        selectedAllergies: List<String>.from(json['selectedAllergies'] ?? []),
        enableStrictMode: json['enableStrictMode'] ?? false,
        enableTraceWarnings: json['enableTraceWarnings'] ?? true,
      );
}

class FamilyProfile {
  final String id;
  final String name;
  final List<String> selectedAllergies;
  final bool enableStrictMode;
  final bool enableTraceWarnings;
  final Color color;
  final String? avatarEmoji;

  FamilyProfile({
    required this.id,
    required this.name,
    required this.selectedAllergies,
    this.enableStrictMode = false,
    this.enableTraceWarnings = true,
    this.color = Colors.blue,
    this.avatarEmoji = '👤',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'selectedAllergies': selectedAllergies,
        'enableStrictMode': enableStrictMode,
        'enableTraceWarnings': enableTraceWarnings,
        'color': color.toARGB32(),
        'avatarEmoji': avatarEmoji,
      };

  factory FamilyProfile.fromJson(Map<String, dynamic> json) => FamilyProfile(
        id: json['id'],
        name: json['name'],
        selectedAllergies: List<String>.from(json['selectedAllergies'] ?? []),
        enableStrictMode: json['enableStrictMode'] ?? false,
        enableTraceWarnings: json['enableTraceWarnings'] ?? true,
        color: Color(json['color'] ?? Colors.blue.toARGB32()),
        avatarEmoji: json['avatarEmoji'] ?? '👤',
      );
}