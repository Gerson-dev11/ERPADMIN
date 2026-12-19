/// Catálogos oficiales de direcciones de El Salvador (CAT-012 / CAT-013 / DTE v2).
///
/// Centraliza Departamentos (14 + extranjeros), Municipios (44 vigentes + extranjeros)
/// y los 262 Distritos oficiales (+ extranjeros) con sus códigos de 2 dígitos de Hacienda SV.
class CatalogosDireccion {
  CatalogosDireccion._();

  static const List<Map<String, String>> _departamentos = [
    {"codigo": "01", "nombre": "AHUACHAPÁN"},
    {"codigo": "02", "nombre": "SANTA ANA"},
    {"codigo": "03", "nombre": "SONSONATE"},
    {"codigo": "04", "nombre": "CHALATENANGO"},
    {"codigo": "05", "nombre": "LA LIBERTAD"},
    {"codigo": "06", "nombre": "SAN SALVADOR"},
    {"codigo": "07", "nombre": "CUSCATLÁN"},
    {"codigo": "08", "nombre": "LA PAZ"},
    {"codigo": "09", "nombre": "CABAÑAS"},
    {"codigo": "10", "nombre": "SAN VICENTE"},
    {"codigo": "11", "nombre": "USULUTÁN"},
    {"codigo": "12", "nombre": "SAN MIGUEL"},
    {"codigo": "13", "nombre": "MORAZÁN"},
    {"codigo": "14", "nombre": "LA UNIÓN"},
    {"codigo": "00", "nombre": "OTRO (EXTRANJEROS)"},
  ];

  static const List<Map<String, String>> _municipios = [
    // AHUACHAPÁN (01)
    {"depto": "01", "codigo": "13", "nombre": "AHUACHAPÁN NORTE"},
    {"depto": "01", "codigo": "14", "nombre": "AHUACHAPÁN CENTRO"},
    {"depto": "01", "codigo": "15", "nombre": "AHUACHAPÁN SUR"},
    // SANTA ANA (02)
    {"depto": "02", "codigo": "14", "nombre": "SANTA ANA NORTE"},
    {"depto": "02", "codigo": "15", "nombre": "SANTA ANA CENTRO"},
    {"depto": "02", "codigo": "16", "nombre": "SANTA ANA ESTE"},
    {"depto": "02", "codigo": "17", "nombre": "SANTA ANA OESTE"},
    // SONSONATE (03)
    {"depto": "03", "codigo": "17", "nombre": "SONSONATE NORTE"},
    {"depto": "03", "codigo": "18", "nombre": "SONSONATE CENTRO"},
    {"depto": "03", "codigo": "19", "nombre": "SONSONATE ESTE"},
    {"depto": "03", "codigo": "20", "nombre": "SONSONATE OESTE"},
    // CHALATENANGO (04)
    {"depto": "04", "codigo": "34", "nombre": "CHALATENANGO NORTE"},
    {"depto": "04", "codigo": "35", "nombre": "CHALATENANGO CENTRO"},
    {"depto": "04", "codigo": "36", "nombre": "CHALATENANGO SUR"},
    // LA LIBERTAD (05)
    {"depto": "05", "codigo": "23", "nombre": "LA LIBERTAD NORTE"},
    {"depto": "05", "codigo": "24", "nombre": "LA LIBERTAD CENTRO"},
    {"depto": "05", "codigo": "25", "nombre": "LA LIBERTAD OESTE"},
    {"depto": "05", "codigo": "26", "nombre": "LA LIBERTAD ESTE"},
    {"depto": "05", "codigo": "27", "nombre": "LA LIBERTAD COSTA"},
    {"depto": "05", "codigo": "28", "nombre": "LA LIBERTAD SUR"},
    // SAN SALVADOR (06)
    {"depto": "06", "codigo": "20", "nombre": "SAN SALVADOR NORTE"},
    {"depto": "06", "codigo": "21", "nombre": "SAN SALVADOR OESTE"},
    {"depto": "06", "codigo": "22", "nombre": "SAN SALVADOR ESTE"},
    {"depto": "06", "codigo": "23", "nombre": "SAN SALVADOR CENTRO"},
    {"depto": "06", "codigo": "24", "nombre": "SAN SALVADOR SUR"},
    // CUSCATLÁN (07)
    {"depto": "07", "codigo": "17", "nombre": "CUSCATLÁN NORTE"},
    {"depto": "07", "codigo": "18", "nombre": "CUSCATLÁN SUR"},
    // LA PAZ (08)
    {"depto": "08", "codigo": "23", "nombre": "LA PAZ OESTE"},
    {"depto": "08", "codigo": "24", "nombre": "LA PAZ CENTRO"},
    {"depto": "08", "codigo": "25", "nombre": "LA PAZ ESTE"},
    // CABAÑAS (09)
    {"depto": "09", "codigo": "10", "nombre": "CABAÑAS ESTE"},
    {"depto": "09", "codigo": "11", "nombre": "CABAÑAS OESTE"},
    // SAN VICENTE (10)
    {"depto": "10", "codigo": "14", "nombre": "SAN VICENTE NORTE"},
    {"depto": "10", "codigo": "15", "nombre": "SAN VICENTE SUR"},
    // USULUTÁN (11)
    {"depto": "11", "codigo": "24", "nombre": "USULUTÁN NORTE"},
    {"depto": "11", "codigo": "25", "nombre": "USULUTÁN ESTE"},
    {"depto": "11", "codigo": "26", "nombre": "USULUTÁN OESTE"},
    // SAN MIGUEL (12)
    {"depto": "12", "codigo": "21", "nombre": "SAN MIGUEL NORTE"},
    {"depto": "12", "codigo": "22", "nombre": "SAN MIGUEL CENTRO"},
    {"depto": "12", "codigo": "23", "nombre": "SAN MIGUEL OESTE"},
    // MORAZÁN (13)
    {"depto": "13", "codigo": "27", "nombre": "MORAZÁN NORTE"},
    {"depto": "13", "codigo": "28", "nombre": "MORAZÁN SUR"},
    // LA UNIÓN (14)
    {"depto": "14", "codigo": "19", "nombre": "LA UNIÓN NORTE"},
    {"depto": "14", "codigo": "20", "nombre": "LA UNIÓN SUR"},
    // EXTRANJEROS (00)
    {"depto": "00", "codigo": "00", "nombre": "OTRO (EXTRANJEROS)"},
  ];

  static const List<Map<String, String>> _distritos = [
    // AHUACHAPÁN (01) - 12 distritos
    {"depto": "01", "muni": "14", "codigo": "01", "nombre": "AHUACHAPÁN"},
    {"depto": "01", "muni": "14", "codigo": "02", "nombre": "APANECA"},
    {"depto": "01", "muni": "13", "codigo": "03", "nombre": "ATIQUIZAYA"},
    {"depto": "01", "muni": "14", "codigo": "04", "nombre": "CONCEPCIÓN DE ATACO"},
    {"depto": "01", "muni": "13", "codigo": "05", "nombre": "EL REFUGIO"},
    {"depto": "01", "muni": "15", "codigo": "06", "nombre": "GUAYMANGO"},
    {"depto": "01", "muni": "15", "codigo": "07", "nombre": "JUJUTLA"},
    {"depto": "01", "muni": "15", "codigo": "08", "nombre": "SAN FRANCISCO MENÉNDEZ"},
    {"depto": "01", "muni": "13", "codigo": "09", "nombre": "SAN LORENZO"},
    {"depto": "01", "muni": "15", "codigo": "10", "nombre": "SAN PEDRO PUXTLA"},
    {"depto": "01", "muni": "14", "codigo": "11", "nombre": "TACUBA"},
    {"depto": "01", "muni": "13", "codigo": "12", "nombre": "TURÍN"},

    // SANTA ANA (02) - 13 distritos
    {"depto": "02", "muni": "17", "codigo": "01", "nombre": "CANDELARIA DE LA FRONTERA"},
    {"depto": "02", "muni": "16", "codigo": "02", "nombre": "COATEPEQUE"},
    {"depto": "02", "muni": "17", "codigo": "03", "nombre": "CHALCHUAPA"},
    {"depto": "02", "muni": "16", "codigo": "04", "nombre": "EL CONGO"},
    {"depto": "02", "muni": "17", "codigo": "05", "nombre": "EL PORVENIR"},
    {"depto": "02", "muni": "14", "codigo": "06", "nombre": "MASAHUAT"},
    {"depto": "02", "muni": "14", "codigo": "07", "nombre": "METAPÁN"},
    {"depto": "02", "muni": "17", "codigo": "08", "nombre": "SAN ANTONIO PAJONAL"},
    {"depto": "02", "muni": "17", "codigo": "09", "nombre": "SAN SEBASTIÁN SALITRILLO"},
    {"depto": "02", "muni": "15", "codigo": "10", "nombre": "SANTA ANA"},
    {"depto": "02", "muni": "14", "codigo": "11", "nombre": "SANTA ROSA GUACHIPILÍN"},
    {"depto": "02", "muni": "17", "codigo": "12", "nombre": "SANTIAGO DE LA FRONTERA"},
    {"depto": "02", "muni": "14", "codigo": "13", "nombre": "TEXISTEPEQUE"},

    // SONSONATE (03) - 16 distritos
    {"depto": "03", "muni": "20", "codigo": "01", "nombre": "ACAJUTLA"},
    {"depto": "03", "muni": "19", "codigo": "02", "nombre": "ARMENIA"},
    {"depto": "03", "muni": "19", "codigo": "03", "nombre": "CALUCO"},
    {"depto": "03", "muni": "19", "codigo": "04", "nombre": "CUISNAHUAT"},
    {"depto": "03", "muni": "19", "codigo": "05", "nombre": "SANTA ISABEL ISHUATÁN"},
    {"depto": "03", "muni": "19", "codigo": "06", "nombre": "IZALCO"},
    {"depto": "03", "muni": "17", "codigo": "07", "nombre": "JUAYÚA"},
    {"depto": "03", "muni": "17", "codigo": "08", "nombre": "NAHUIZALCO"},
    {"depto": "03", "muni": "18", "codigo": "09", "nombre": "NAHULINGO"},
    {"depto": "03", "muni": "17", "codigo": "10", "nombre": "SALCOATITÁN"},
    {"depto": "03", "muni": "18", "codigo": "11", "nombre": "SAN ANTONIO DEL MONTE"},
    {"depto": "03", "muni": "19", "codigo": "12", "nombre": "SAN JULIÁN"},
    {"depto": "03", "muni": "17", "codigo": "13", "nombre": "SANTA CATARINA MASAHUAT"},
    {"depto": "03", "muni": "18", "codigo": "14", "nombre": "SANTO DOMINGO DE GUZMÁN"},
    {"depto": "03", "muni": "18", "codigo": "15", "nombre": "SONSONATE"},
    {"depto": "03", "muni": "18", "codigo": "16", "nombre": "SONZACATE"},

    // CHALATENANGO (04) - 33 distritos
    {"depto": "04", "muni": "35", "codigo": "01", "nombre": "AGUA CALIENTE"},
    {"depto": "04", "muni": "36", "codigo": "02", "nombre": "ARCATAO"},
    {"depto": "04", "muni": "36", "codigo": "03", "nombre": "AZACUALPA"},
    {"depto": "04", "muni": "34", "codigo": "04", "nombre": "CITALÁ"},
    {"depto": "04", "muni": "36", "codigo": "05", "nombre": "COMALAPA"},
    {"depto": "04", "muni": "36", "codigo": "06", "nombre": "CONCEPCIÓN QUEZALTEPEQUE"},
    {"depto": "04", "muni": "36", "codigo": "07", "nombre": "CHALATENANGO"},
    {"depto": "04", "muni": "35", "codigo": "08", "nombre": "DULCE NOMBRE DE MARÍA"},
    {"depto": "04", "muni": "36", "codigo": "09", "nombre": "EL CARRIZAL"},
    {"depto": "04", "muni": "35", "codigo": "10", "nombre": "EL PARAÍSO"},
    {"depto": "04", "muni": "36", "codigo": "11", "nombre": "LA LAGUNA"},
    {"depto": "04", "muni": "34", "codigo": "12", "nombre": "LA PALMA"},
    {"depto": "04", "muni": "35", "codigo": "13", "nombre": "LA REINA"},
    {"depto": "04", "muni": "36", "codigo": "14", "nombre": "LAS VUELTAS"},
    {"depto": "04", "muni": "36", "codigo": "15", "nombre": "NOMBRE DE JESÚS"},
    {"depto": "04", "muni": "35", "codigo": "16", "nombre": "NUEVA CONCEPCIÓN"},
    {"depto": "04", "muni": "36", "codigo": "17", "nombre": "NUEVA TRINIDAD"},
    {"depto": "04", "muni": "36", "codigo": "18", "nombre": "OJOS DE AGUA"},
    {"depto": "04", "muni": "36", "codigo": "19", "nombre": "POTONICO"},
    {"depto": "04", "muni": "36", "codigo": "20", "nombre": "SAN ANTONIO DE LA CRUZ"},
    {"depto": "04", "muni": "36", "codigo": "21", "nombre": "SAN ANTONIO LOS RANCHOS"},
    {"depto": "04", "muni": "35", "codigo": "22", "nombre": "SAN FERNANDO"},
    {"depto": "04", "muni": "36", "codigo": "23", "nombre": "SAN FRANCISCO LEMPA"},
    {"depto": "04", "muni": "35", "codigo": "24", "nombre": "SAN FRANCISCO MORAZÁN"},
    {"depto": "04", "muni": "34", "codigo": "25", "nombre": "SAN IGNACIO"},
    {"depto": "04", "muni": "36", "codigo": "26", "nombre": "SAN ISIDRO LABRADOR"},
    {"depto": "04", "muni": "36", "codigo": "27", "nombre": "SAN JOSÉ CANCASQUE"},
    {"depto": "04", "muni": "36", "codigo": "28", "nombre": "SAN JOSÉ LAS FLORES"},
    {"depto": "04", "muni": "36", "codigo": "29", "nombre": "SAN LUIS DEL CARMEN"},
    {"depto": "04", "muni": "36", "codigo": "30", "nombre": "SAN MIGUEL DE MERCEDES"},
    {"depto": "04", "muni": "35", "codigo": "31", "nombre": "SAN RAFAEL"},
    {"depto": "04", "muni": "35", "codigo": "32", "nombre": "SANTA RITA"},
    {"depto": "04", "muni": "35", "codigo": "33", "nombre": "TEJUTLA"},

    // LA LIBERTAD (05) - 22 distritos
    {"depto": "05", "muni": "26", "codigo": "01", "nombre": "ANTIGUO CUSCATLÁN"},
    {"depto": "05", "muni": "24", "codigo": "02", "nombre": "CIUDAD ARCE"},
    {"depto": "05", "muni": "25", "codigo": "03", "nombre": "COLÓN"},
    {"depto": "05", "muni": "28", "codigo": "04", "nombre": "COMASAGUA"},
    {"depto": "05", "muni": "27", "codigo": "05", "nombre": "CHILTIUPÁN"},
    {"depto": "05", "muni": "26", "codigo": "06", "nombre": "HUIZÚCAR"},
    {"depto": "05", "muni": "25", "codigo": "07", "nombre": "JAYAQUE"},
    {"depto": "05", "muni": "27", "codigo": "08", "nombre": "JICALAPA"},
    {"depto": "05", "muni": "27", "codigo": "09", "nombre": "LA LIBERTAD"},
    {"depto": "05", "muni": "26", "codigo": "10", "nombre": "NUEVO CUSCATLÁN"},
    {"depto": "05", "muni": "28", "codigo": "11", "nombre": "SANTA TECLA"},
    {"depto": "05", "muni": "23", "codigo": "12", "nombre": "QUEZALTEPEQUE"},
    {"depto": "05", "muni": "25", "codigo": "13", "nombre": "SACACOYO"},
    {"depto": "05", "muni": "26", "codigo": "14", "nombre": "SAN JOSÉ VILLANUEVA"},
    {"depto": "05", "muni": "24", "codigo": "15", "nombre": "SAN JUAN OPICO"},
    {"depto": "05", "muni": "23", "codigo": "16", "nombre": "SAN MATÍAS"},
    {"depto": "05", "muni": "23", "codigo": "17", "nombre": "SAN PABLO TACACHICO"},
    {"depto": "05", "muni": "27", "codigo": "18", "nombre": "TAMANIQUE"},
    {"depto": "05", "muni": "25", "codigo": "19", "nombre": "TALNIQUE"},
    {"depto": "05", "muni": "27", "codigo": "20", "nombre": "TEOTEPEQUE"},
    {"depto": "05", "muni": "25", "codigo": "21", "nombre": "TEPECOYO"},
    {"depto": "05", "muni": "26", "codigo": "22", "nombre": "ZARAGOZA"},

    // SAN SALVADOR (06) - 19 distritos
    {"depto": "06", "muni": "20", "codigo": "01", "nombre": "AGUILARES"},
    {"depto": "06", "muni": "21", "codigo": "02", "nombre": "APOPA"},
    {"depto": "06", "muni": "23", "codigo": "03", "nombre": "AYUTUXTEPEQUE"},
    {"depto": "06", "muni": "23", "codigo": "04", "nombre": "CUSCATANCINGO"},
    {"depto": "06", "muni": "20", "codigo": "05", "nombre": "EL PAISNAL"},
    {"depto": "06", "muni": "20", "codigo": "06", "nombre": "GUAZAPA"},
    {"depto": "06", "muni": "22", "codigo": "07", "nombre": "ILOPANGO"},
    {"depto": "06", "muni": "23", "codigo": "08", "nombre": "MEJICANOS"},
    {"depto": "06", "muni": "21", "codigo": "09", "nombre": "NEJAPA"},
    {"depto": "06", "muni": "24", "codigo": "10", "nombre": "PANCHIMALCO"},
    {"depto": "06", "muni": "24", "codigo": "11", "nombre": "ROSARIO DE MORA"},
    {"depto": "06", "muni": "24", "codigo": "12", "nombre": "SAN MARCOS"},
    {"depto": "06", "muni": "22", "codigo": "13", "nombre": "SAN MARTÍN"},
    {"depto": "06", "muni": "23", "codigo": "14", "nombre": "SAN SALVADOR"},
    {"depto": "06", "muni": "24", "codigo": "15", "nombre": "SANTIAGO TEXACUANGOS"},
    {"depto": "06", "muni": "24", "codigo": "16", "nombre": "SANTO TOMÁS"},
    {"depto": "06", "muni": "22", "codigo": "17", "nombre": "SOYAPANGO"},
    {"depto": "06", "muni": "22", "codigo": "18", "nombre": "TONACATEPEQUE"},
    {"depto": "06", "muni": "23", "codigo": "19", "nombre": "CIUDAD DELGADO"},

    // CUSCATLÁN (07) - 16 distritos
    {"depto": "07", "muni": "18", "codigo": "01", "nombre": "CANDELARIA"},
    {"depto": "07", "muni": "18", "codigo": "02", "nombre": "COJUTEPEQUE"},
    {"depto": "07", "muni": "18", "codigo": "03", "nombre": "EL CARMEN"},
    {"depto": "07", "muni": "18", "codigo": "04", "nombre": "EL ROSARIO"},
    {"depto": "07", "muni": "18", "codigo": "05", "nombre": "MONTE SAN JUAN"},
    {"depto": "07", "muni": "17", "codigo": "06", "nombre": "ORATORIO DE CONCEPCIÓN"},
    {"depto": "07", "muni": "17", "codigo": "07", "nombre": "SAN BARTOLOMÉ PERULAPÍA"},
    {"depto": "07", "muni": "18", "codigo": "08", "nombre": "SAN CRISTÓBAL"},
    {"depto": "07", "muni": "17", "codigo": "09", "nombre": "SAN JOSÉ GUAYABAL"},
    {"depto": "07", "muni": "17", "codigo": "10", "nombre": "SAN PEDRO PERULAPÁN"},
    {"depto": "07", "muni": "18", "codigo": "11", "nombre": "SAN RAFAEL CEDROS"},
    {"depto": "07", "muni": "18", "codigo": "12", "nombre": "SAN RAMÓN"},
    {"depto": "07", "muni": "18", "codigo": "13", "nombre": "SANTA CRUZ ANALQUITO"},
    {"depto": "07", "muni": "18", "codigo": "14", "nombre": "SANTA CRUZ MICHAPA"},
    {"depto": "07", "muni": "17", "codigo": "15", "nombre": "SUCHITOTO"},
    {"depto": "07", "muni": "18", "codigo": "16", "nombre": "TENANCINGO"},

    // LA PAZ (08) - 22 distritos
    {"depto": "08", "muni": "23", "codigo": "01", "nombre": "CUYULTITÁN"},
    {"depto": "08", "muni": "24", "codigo": "02", "nombre": "EL ROSARIO"},
    {"depto": "08", "muni": "24", "codigo": "03", "nombre": "JERUSALÉN"},
    {"depto": "08", "muni": "24", "codigo": "04", "nombre": "MERCEDES LA CEIBA"},
    {"depto": "08", "muni": "23", "codigo": "05", "nombre": "OLOCUILTA"},
    {"depto": "08", "muni": "24", "codigo": "06", "nombre": "PARAÍSO DE OSORIO"},
    {"depto": "08", "muni": "24", "codigo": "07", "nombre": "SAN ANTONIO MASAHUAT"},
    {"depto": "08", "muni": "24", "codigo": "08", "nombre": "SAN EMIGDIO"},
    {"depto": "08", "muni": "23", "codigo": "09", "nombre": "SAN FRANCISCO CHINAMECA"},
    {"depto": "08", "muni": "25", "codigo": "10", "nombre": "SAN JUAN NONUALCO"},
    {"depto": "08", "muni": "23", "codigo": "11", "nombre": "SAN JUAN TALPA"},
    {"depto": "08", "muni": "24", "codigo": "12", "nombre": "SAN JUAN TEPEZONTES"},
    {"depto": "08", "muni": "23", "codigo": "13", "nombre": "SAN LUIS TALPA"},
    {"depto": "08", "muni": "24", "codigo": "14", "nombre": "SAN MIGUEL TEPEZONTES"},
    {"depto": "08", "muni": "23", "codigo": "15", "nombre": "SAN PEDRO MASAHUAT"},
    {"depto": "08", "muni": "24", "codigo": "16", "nombre": "SAN PEDRO NONUALCO"},
    {"depto": "08", "muni": "25", "codigo": "17", "nombre": "SAN RAFAEL OBRAJUELO"},
    {"depto": "08", "muni": "24", "codigo": "18", "nombre": "SANTA MARÍA OSTUMA"},
    {"depto": "08", "muni": "24", "codigo": "19", "nombre": "SANTIAGO NONUALCO"},
    {"depto": "08", "muni": "23", "codigo": "20", "nombre": "TAPALHUACA"},
    {"depto": "08", "muni": "25", "codigo": "21", "nombre": "ZACATECOLUCA"},
    {"depto": "08", "muni": "24", "codigo": "22", "nombre": "SAN LUIS LA HERRADURA"},

    // CABAÑAS (09) - 9 distritos
    {"depto": "09", "muni": "11", "codigo": "01", "nombre": "CINQUERA"},
    {"depto": "09", "muni": "10", "codigo": "02", "nombre": "GUACOTECTI"},
    {"depto": "09", "muni": "11", "codigo": "03", "nombre": "ILOBASCO"},
    {"depto": "09", "muni": "11", "codigo": "04", "nombre": "JUTIAPA"},
    {"depto": "09", "muni": "10", "codigo": "05", "nombre": "SAN ISIDRO"},
    {"depto": "09", "muni": "10", "codigo": "06", "nombre": "SENSUNTEPEQUE"},
    {"depto": "09", "muni": "11", "codigo": "07", "nombre": "TEJUTEPEQUE"},
    {"depto": "09", "muni": "10", "codigo": "08", "nombre": "VICTORIA"},
    {"depto": "09", "muni": "10", "codigo": "09", "nombre": "DOLORES"},

    // SAN VICENTE (10) - 13 distritos
    {"depto": "10", "muni": "14", "codigo": "01", "nombre": "APASTEPEQUE"},
    {"depto": "10", "muni": "15", "codigo": "02", "nombre": "GUADALUPE"},
    {"depto": "10", "muni": "15", "codigo": "03", "nombre": "SAN CAYETANO ISTEPEQUE"},
    {"depto": "10", "muni": "14", "codigo": "04", "nombre": "SANTA CLARA"},
    {"depto": "10", "muni": "14", "codigo": "05", "nombre": "SANTO DOMINGO"},
    {"depto": "10", "muni": "14", "codigo": "06", "nombre": "SAN ESTEBAN CATARINA"},
    {"depto": "10", "muni": "14", "codigo": "07", "nombre": "SAN ILDEFONSO"},
    {"depto": "10", "muni": "14", "codigo": "08", "nombre": "SAN LORENZO"},
    {"depto": "10", "muni": "14", "codigo": "09", "nombre": "SAN SEBASTIÁN"},
    {"depto": "10", "muni": "15", "codigo": "10", "nombre": "SAN VICENTE"},
    {"depto": "10", "muni": "15", "codigo": "11", "nombre": "TECOLUCA"},
    {"depto": "10", "muni": "15", "codigo": "12", "nombre": "TEPETITÁN"},
    {"depto": "10", "muni": "15", "codigo": "13", "nombre": "VERAPAZ"},

    // USULUTÁN (11) - 23 distritos
    {"depto": "11", "muni": "24", "codigo": "01", "nombre": "ALEGRÍA"},
    {"depto": "11", "muni": "24", "codigo": "02", "nombre": "BERLÍN"},
    {"depto": "11", "muni": "25", "codigo": "03", "nombre": "CALIFORNIA"},
    {"depto": "11", "muni": "25", "codigo": "04", "nombre": "CONCEPCIÓN BATRES"},
    {"depto": "11", "muni": "24", "codigo": "05", "nombre": "EL TRIUNFO"},
    {"depto": "11", "muni": "25", "codigo": "06", "nombre": "EREGUAYQUÍN"},
    {"depto": "11", "muni": "24", "codigo": "07", "nombre": "ESTANZUELAS"},
    {"depto": "11", "muni": "26", "codigo": "08", "nombre": "JIQUILISCO"},
    {"depto": "11", "muni": "24", "codigo": "09", "nombre": "JUCUAPA"},
    {"depto": "11", "muni": "25", "codigo": "10", "nombre": "JUCUARÁN"},
    {"depto": "11", "muni": "24", "codigo": "11", "nombre": "MERCEDES UMAÑA"},
    {"depto": "11", "muni": "24", "codigo": "12", "nombre": "NUEVA GRANADA"},
    {"depto": "11", "muni": "25", "codigo": "13", "nombre": "OZATLÁN"},
    {"depto": "11", "muni": "26", "codigo": "14", "nombre": "PUERTO EL TRIUNFO"},
    {"depto": "11", "muni": "26", "codigo": "15", "nombre": "SAN AGUSTÍN"},
    {"depto": "11", "muni": "24", "codigo": "16", "nombre": "SAN BUENAVENTURA"},
    {"depto": "11", "muni": "25", "codigo": "17", "nombre": "SAN DIONISIO"},
    {"depto": "11", "muni": "25", "codigo": "18", "nombre": "SANTA ELENA"},
    {"depto": "11", "muni": "26", "codigo": "19", "nombre": "SAN FRANCISCO JAVIER"},
    {"depto": "11", "muni": "25", "codigo": "20", "nombre": "SANTA MARÍA"},
    {"depto": "11", "muni": "24", "codigo": "21", "nombre": "SANTIAGO DE MARÍA"},
    {"depto": "11", "muni": "25", "codigo": "22", "nombre": "TECAPÁN"},
    {"depto": "11", "muni": "25", "codigo": "23", "nombre": "USULUTÁN"},

    // SAN MIGUEL (12) - 20 distritos
    {"depto": "12", "muni": "21", "codigo": "01", "nombre": "CAROLINA"},
    {"depto": "12", "muni": "21", "codigo": "02", "nombre": "CIUDAD BARRIOS"},
    {"depto": "12", "muni": "22", "codigo": "03", "nombre": "COMACARÁN"},
    {"depto": "12", "muni": "21", "codigo": "04", "nombre": "CHAPELTIQUE"},
    {"depto": "12", "muni": "23", "codigo": "05", "nombre": "CHINAMECA"},
    {"depto": "12", "muni": "22", "codigo": "06", "nombre": "CHIRILAGUA"},
    {"depto": "12", "muni": "23", "codigo": "07", "nombre": "EL TRÁNSITO"},
    {"depto": "12", "muni": "23", "codigo": "08", "nombre": "LOLOTIQUE"},
    {"depto": "12", "muni": "22", "codigo": "09", "nombre": "MONCAGUA"},
    {"depto": "12", "muni": "23", "codigo": "10", "nombre": "NUEVA GUADALUPE"},
    {"depto": "12", "muni": "21", "codigo": "11", "nombre": "NUEVO EDÉN DE SAN JUAN"},
    {"depto": "12", "muni": "22", "codigo": "12", "nombre": "QUELEPA"},
    {"depto": "12", "muni": "21", "codigo": "13", "nombre": "SAN ANTONIO DEL MOSCO"},
    {"depto": "12", "muni": "21", "codigo": "14", "nombre": "SAN GERARDO"},
    {"depto": "12", "muni": "23", "codigo": "15", "nombre": "SAN JORGE"},
    {"depto": "12", "muni": "21", "codigo": "16", "nombre": "SAN LUIS DE LA REINA"},
    {"depto": "12", "muni": "22", "codigo": "17", "nombre": "SAN MIGUEL"},
    {"depto": "12", "muni": "23", "codigo": "18", "nombre": "SAN RAFAEL ORIENTE"},
    {"depto": "12", "muni": "21", "codigo": "19", "nombre": "SESORI"},
    {"depto": "12", "muni": "22", "codigo": "20", "nombre": "ULUAZAPA"},

    // MORAZÁN (13) - 26 distritos
    {"depto": "13", "muni": "27", "codigo": "01", "nombre": "ARAMBALA"},
    {"depto": "13", "muni": "27", "codigo": "02", "nombre": "CACAOPERA"},
    {"depto": "13", "muni": "27", "codigo": "03", "nombre": "CORINTO"},
    {"depto": "13", "muni": "28", "codigo": "04", "nombre": "CHILANGA"},
    {"depto": "13", "muni": "28", "codigo": "05", "nombre": "DELICIAS DE CONCEPCIÓN"},
    {"depto": "13", "muni": "28", "codigo": "06", "nombre": "EL DIVISADERO"},
    {"depto": "13", "muni": "27", "codigo": "07", "nombre": "EL ROSARIO"},
    {"depto": "13", "muni": "28", "codigo": "08", "nombre": "GUALOCOCTI"},
    {"depto": "13", "muni": "28", "codigo": "09", "nombre": "GUATAJIAGUA"},
    {"depto": "13", "muni": "27", "codigo": "10", "nombre": "JOATECA"},
    {"depto": "13", "muni": "27", "codigo": "11", "nombre": "JOCOAITIQUE"},
    {"depto": "13", "muni": "28", "codigo": "12", "nombre": "JOCORO"},
    {"depto": "13", "muni": "28", "codigo": "13", "nombre": "LOLOTIQUILLO"},
    {"depto": "13", "muni": "27", "codigo": "14", "nombre": "MEANGUERA"},
    {"depto": "13", "muni": "28", "codigo": "15", "nombre": "OSICALA"},
    {"depto": "13", "muni": "27", "codigo": "16", "nombre": "PERQUÍN"},
    {"depto": "13", "muni": "28", "codigo": "17", "nombre": "SAN CARLOS"},
    {"depto": "13", "muni": "27", "codigo": "18", "nombre": "SAN FERNANDO"},
    {"depto": "13", "muni": "28", "codigo": "19", "nombre": "SAN FRANCISCO GOTERA"},
    {"depto": "13", "muni": "27", "codigo": "20", "nombre": "SAN ISIDRO"},
    {"depto": "13", "muni": "28", "codigo": "21", "nombre": "SAN SIMÓN"},
    {"depto": "13", "muni": "28", "codigo": "22", "nombre": "SENSEMBRA"},
    {"depto": "13", "muni": "28", "codigo": "23", "nombre": "SOCIEDAD"},
    {"depto": "13", "muni": "27", "codigo": "24", "nombre": "TOROLA"},
    {"depto": "13", "muni": "28", "codigo": "25", "nombre": "YAMABAL"},
    {"depto": "13", "muni": "28", "codigo": "26", "nombre": "YOLOAIQUÍN"},

    // LA UNIÓN (14) - 18 distritos
    {"depto": "14", "muni": "19", "codigo": "01", "nombre": "ANAMORÓS"},
    {"depto": "14", "muni": "19", "codigo": "02", "nombre": "BOLÍVAR"},
    {"depto": "14", "muni": "19", "codigo": "03", "nombre": "CONCEPCIÓN DE ORIENTE"},
    {"depto": "14", "muni": "20", "codigo": "04", "nombre": "CONCHAGUA"},
    {"depto": "14", "muni": "20", "codigo": "05", "nombre": "EL CARMEN"},
    {"depto": "14", "muni": "19", "codigo": "06", "nombre": "EL SAUCE"},
    {"depto": "14", "muni": "20", "codigo": "07", "nombre": "INTIPUCÁ"},
    {"depto": "14", "muni": "20", "codigo": "08", "nombre": "LA UNIÓN"},
    {"depto": "14", "muni": "19", "codigo": "09", "nombre": "LISLIQUE"},
    {"depto": "14", "muni": "20", "codigo": "10", "nombre": "MEANGUERA DEL GOLFO"},
    {"depto": "14", "muni": "19", "codigo": "11", "nombre": "NUEVA ESPARTA"},
    {"depto": "14", "muni": "19", "codigo": "12", "nombre": "PASAQUINA"},
    {"depto": "14", "muni": "19", "codigo": "13", "nombre": "POLORÓS"},
    {"depto": "14", "muni": "20", "codigo": "14", "nombre": "SAN ALEJO"},
    {"depto": "14", "muni": "19", "codigo": "15", "nombre": "SAN JOSÉ"},
    {"depto": "14", "muni": "19", "codigo": "16", "nombre": "SANTA ROSA DE LIMA"},
    {"depto": "14", "muni": "20", "codigo": "17", "nombre": "YAYANTIQUE"},
    {"depto": "14", "muni": "20", "codigo": "18", "nombre": "YUCUAIQUÍN"},

    // EXTRANJEROS (00)
    {"depto": "00", "muni": "00", "codigo": "00", "nombre": "OTRO (EXTRANJEROS)"},
  ];

  static List<Map<String, String>> get departamentos => _departamentos;

  static List<Map<String, String>> municipiosPorDepto(String? deptoCodigo) {
    if (deptoCodigo == null || deptoCodigo.isEmpty) return [];
    return _municipios.where((m) => m['depto'] == deptoCodigo).toList();
  }

  static List<Map<String, String>> distritosPorMunicipio(
    String? deptoCodigo,
    String? muniCodigo,
  ) {
    if (deptoCodigo == null ||
        deptoCodigo.isEmpty ||
        muniCodigo == null ||
        muniCodigo.isEmpty) {
      return [];
    }
    return _distritos
        .where((d) => d['depto'] == deptoCodigo && d['muni'] == muniCodigo)
        .toList();
  }

  static String? nombreDepartamento(String? codigo) {
    if (codigo == null || codigo.isEmpty) return null;
    for (final d in _departamentos) {
      if (d['codigo'] == codigo) return d['nombre'];
    }
    return null;
  }

  static String? nombreMunicipio(String? depto, String? muni) {
    if (depto == null || depto.isEmpty || muni == null || muni.isEmpty) {
      return null;
    }
    for (final m in _municipios) {
      if (m['depto'] == depto && m['codigo'] == muni) return m['nombre'];
    }
    return null;
  }

  static String? nombreDistrito(String? depto, String? muni, String? distrito) {
    if (depto == null ||
        depto.isEmpty ||
        muni == null ||
        muni.isEmpty ||
        distrito == null ||
        distrito.isEmpty) {
      return null;
    }
    for (final d in _distritos) {
      if (d['depto'] == depto &&
          d['muni'] == muni &&
          d['codigo'] == distrito) {
        return d['nombre'];
      }
    }
    return null;
  }

  /// Traduce códigos de departamento, municipio y distrito a un texto legible.
  static String? direccionFormateada({
    String? departamento,
    String? municipio,
    String? distrito,
    String? complemento,
  }) {
    final dep = departamento?.trim();
    final mun = municipio?.trim();
    final dist = distrito?.trim();

    final depNombre = (dep != null && dep.isNotEmpty)
        ? (nombreDepartamento(dep) ?? dep)
        : null;
    final munNombre = (mun != null && mun.isNotEmpty)
        ? (nombreMunicipio(dep, mun) ?? mun)
        : null;
    final distNombre = (dist != null && dist.isNotEmpty)
        ? (nombreDistrito(dep, mun, dist) ?? dist)
        : null;
    final comp = complemento?.trim();

    final partes = <String>[
      if (depNombre != null && depNombre.isNotEmpty) depNombre,
      if (munNombre != null && munNombre.isNotEmpty) munNombre,
      if (distNombre != null && distNombre.isNotEmpty) distNombre,
      if (comp != null && comp.isNotEmpty) comp,
    ];
    if (partes.isEmpty) return null;
    return partes.join(', ');
  }

  /// Formatea un campo `direccion` de DTE (Map o String) traduciendo códigos.
  static String? desdeMapa(Object? rawDireccion) {
    if (rawDireccion is Map) {
      return direccionFormateada(
        departamento: rawDireccion['departamento']?.toString(),
        municipio: rawDireccion['municipio']?.toString(),
        distrito: rawDireccion['distrito']?.toString(),
        complemento: rawDireccion['complemento']?.toString(),
      );
    }
    final text = rawDireccion?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
