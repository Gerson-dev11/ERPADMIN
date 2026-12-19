class ActividadEconomica {
  final String codigo;
  final String descripcion;

  ActividadEconomica({
    required this.codigo,
    required this.descripcion,
  });
}

class ActividadesEconomicasData {
  static final List<ActividadEconomica> actividades = [
    // PRODUCCIÓN AGRÍCOLA, PECUARIA, CAZA Y ACTIVIDADES DE SERVICIOS CONEXAS
    ActividadEconomica(
      codigo: '01111',
      descripcion: 'CULTIVO DE CEREALES EXCEPTO ARROZ Y PARA FORRAJES',
    ),
    ActividadEconomica(
      codigo: '01112',
      descripcion: 'CULTIVO DE LEGUMBRES',
    ),
    ActividadEconomica(
      codigo: '01113',
      descripcion: 'CULTIVO DE SEMILLAS OLEAGINOSAS',
    ),
    ActividadEconomica(
      codigo: '01114',
      descripcion: 'CULTIVO DE PLANTAS PARA LA PREPARACIÓN DE SEMILLAS',
    ),
    ActividadEconomica(
      codigo: '01119',
      descripcion: 'CULTIVO DE OTROS CEREALES EXCEPTO ARROZ Y FORRAJEROS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '01120',
      descripcion: 'CULTIVO DE ARROZ',
    ),
    ActividadEconomica(
      codigo: '01131',
      descripcion: 'CULTIVO DE RAÍCES Y TUBÉRCULOS',
    ),
    ActividadEconomica(
      codigo: '01132',
      descripcion: 'CULTIVO DE BROTES, BULBOS, VEGETALES TUBÉRCULOS Y CULTIVOS SIMILARES',
    ),
    ActividadEconomica(
      codigo: '01133',
      descripcion: 'CULTIVO HORTÍCOLA DE FRUTO',
    ),
    ActividadEconomica(
      codigo: '01134',
      descripcion: 'CULTIVO DE HORTALIZAS DE HOJA Y OTRAS HORTALIZAS NCP',
    ),
    ActividadEconomica(
      codigo: '01140',
      descripcion: 'CULTIVO DE CAÑA DE AZÚCAR',
    ),
    ActividadEconomica(
      codigo: '01150',
      descripcion: 'CULTIVO DE TABACO',
    ),
    ActividadEconomica(
      codigo: '01161',
      descripcion: 'CULTIVO DE ALGODÓN',
    ),
    ActividadEconomica(
      codigo: '01162',
      descripcion: 'CULTIVO DE FIBRAS VEGETALES EXCEPTO ALGODÓN',
    ),
    ActividadEconomica(
      codigo: '01191',
      descripcion: 'CULTIVO DE PLANTAS NO PERENNES PARA LA PRODUCCIÓN DE SEMILLAS Y FLORES',
    ),
    ActividadEconomica(
      codigo: '01192',
      descripcion: 'CULTIVO DE CEREALES Y PASTOS PARA LA ALIMENTACIÓN ANIMAL',
    ),
    ActividadEconomica(
      codigo: '01199',
      descripcion: 'PRODUCCIÓN DE CULTIVOS NO ESTACIONALES NCP',
    ),
    ActividadEconomica(
      codigo: '01220',
      descripcion: 'CULTIVO DE FRUTAS TROPICALES',
    ),
    ActividadEconomica(
      codigo: '01230',
      descripcion: 'CULTIVO DE CÍTRICOS',
    ),
    ActividadEconomica(
      codigo: '01240',
      descripcion: 'CULTIVO DE FRUTAS DE PEPITA Y HUESO',
    ),
    ActividadEconomica(
      codigo: '01251',
      descripcion: 'CULTIVO DE FRUTAS NCP',
    ),
    ActividadEconomica(
      codigo: '01252',
      descripcion: 'CULTIVO DE OTROS FRUTOS Y NUECES DE ÁRBOLES Y ARBUSTOS',
    ),
    ActividadEconomica(
      codigo: '01260',
      descripcion: 'CULTIVO DE FRUTOS OLEAGINOSOS',
    ),
    ActividadEconomica(
      codigo: '01271',
      descripcion: 'CULTIVO DE CAFÉ',
    ),
    ActividadEconomica(
      codigo: '01272',
      descripcion: 'CULTIVO DE PLANTAS PARA LA ELABORACIÓN DE BEBIDAS EXCEPTO CAFÉ',
    ),
    ActividadEconomica(
      codigo: '01281',
      descripcion: 'CULTIVO DE ESPECIAS Y AROMÁTICAS',
    ),
    ActividadEconomica(
      codigo: '01282',
      descripcion: 'CULTIVO DE PLANTAS PARA LA OBTENCIÓN DE PRODUCTOS MEDICINALES Y FARMACÉUTICOS',
    ),
    ActividadEconomica(
      codigo: '01291',
      descripcion: 'CULTIVO DE ÁRBOLES DE HULE (CAUCHO) PARA LA OBTENCIÓN DE LÁTEX',
    ),
    ActividadEconomica(
      codigo: '01292',
      descripcion: 'CULTIVO DE PLANTAS PARA LA OBTENCIÓN DE PRODUCTOS QUÍMICOS Y COLORANTES',
    ),
    ActividadEconomica(
      codigo: '01299',
      descripcion: 'PRODUCCIÓN DE CULTIVOS PERENNES NCP',
    ),
    ActividadEconomica(
      codigo: '01300',
      descripcion: 'PROPAGACIÓN DE PLANTAS',
    ),
    ActividadEconomica(
      codigo: '01301',
      descripcion: 'CULTIVO DE PLANTAS Y FLORES ORNAMENTALES',
    ),
    ActividadEconomica(
      codigo: '01410',
      descripcion: 'CRÍA Y ENGORDE DE GANADO BOVINO',
    ),
    ActividadEconomica(
      codigo: '01420',
      descripcion: 'CRÍA DE CABALLOS Y OTROS EQUINOS',
    ),
    ActividadEconomica(
      codigo: '01440',
      descripcion: 'CRÍA DE OVEJAS Y CABRAS',
    ),
    ActividadEconomica(
      codigo: '01450',
      descripcion: 'CRÍA DE CERDOS',
    ),
    ActividadEconomica(
      codigo: '01460',
      descripcion: 'CRÍA DE AVES DE CORRAL Y PRODUCCIÓN DE HUEVOS',
    ),
    ActividadEconomica(
      codigo: '01491',
      descripcion: 'CRÍA DE ABEJAS APICULTURA PARA LA OBTENCIÓN DE MIEL Y OTROS PRODUCTOS APÍCOLAS',
    ),
    ActividadEconomica(
      codigo: '01492',
      descripcion: 'CRÍA DE CONEJOS',
    ),
    ActividadEconomica(
      codigo: '01493',
      descripcion: 'CRÍA DE IGUANAS Y GARROBOS',
    ),
    ActividadEconomica(
      codigo: '01494',
      descripcion: 'CRÍA DE MARIPOSAS Y OTROS INSECTOS',
    ),
    ActividadEconomica(
      codigo: '01499',
      descripcion: 'CRÍA Y OBTENCIÓN DE PRODUCTOS ANIMALES N.C.P.',
    ),
    ActividadEconomica(
      codigo: '01500',
      descripcion: 'CULTIVO DE PRODUCTOS AGRÍCOLAS EN COMBINACIÓN CON LA CRÍA DE ANIMALES',
    ),
    ActividadEconomica(
      codigo: '01611',
      descripcion: 'SERVICIOS DE MAQUINARIA AGRÍCOLA',
    ),
    ActividadEconomica(
      codigo: '01612',
      descripcion: 'CONTROL DE PLAGAS',
    ),
    ActividadEconomica(
      codigo: '01613',
      descripcion: 'SERVICIOS DE RIEGO',
    ),
    ActividadEconomica(
      codigo: '01614',
      descripcion: 'SERVICIOS DE CONTRATACIÓN DE MANO DE OBRA PARA LA AGRICULTURA',
    ),
    ActividadEconomica(
      codigo: '01619',
      descripcion: 'SERVICIOS AGRÍCOLAS NCP',
    ),
    ActividadEconomica(
      codigo: '01621',
      descripcion: 'ACTIVIDADES PARA MEJORAR LA REPRODUCCIÓN, EL CRECIMIENTO Y EL RENDIMIENTO DE LOS ANIMALES Y SUS PRODUCTOS',
    ),
    ActividadEconomica(
      codigo: '01622',
      descripcion: 'SERVICIOS DE MANO DE OBRA PECUARIA',
    ),
    ActividadEconomica(
      codigo: '01629',
      descripcion: 'SERVICIOS PECUARIOS NCP',
    ),
    ActividadEconomica(
      codigo: '01631',
      descripcion: 'LABORES POST COSECHA DE PREPARACIÓN DE LOS PRODUCTOS AGRÍCOLAS PARA SU COMERCIALIZACIÓN O PARA LA INDUSTRIA',
    ),
    ActividadEconomica(
      codigo: '01632',
      descripcion: 'SERVICIO DE BENEFICIO DE CAFÉ',
    ),
    ActividadEconomica(
      codigo: '01633',
      descripcion: 'SERVICIO DE BENEFICIADO DE PLANTAS TEXTILES (INCLUYE EL BENEFICIADO CUANDO ESTE ES REALIZADO EN LA MISMA EXPLOTACIÓN AGROPECUARIA)',
    ),
    ActividadEconomica(
      codigo: '01640',
      descripcion: 'TRATAMIENTO DE SEMILLAS PARA LA PROPAGACIÓN',
    ),
    ActividadEconomica(
      codigo: '01700',
      descripcion: 'CAZA ORDINARIA Y MEDIANTE TRAMPAS, REPOBLACIÓN DE ANIMALES DE CAZA Y SERVICIOS CONEXOS',
    ),
    
    // SILVICULTURA Y EXTRACCIÓN DE MADERA
    ActividadEconomica(
      codigo: '02100',
      descripcion: 'SILVICULTURA Y OTRAS ACTIVIDADES FORESTALES',
    ),
    ActividadEconomica(
      codigo: '02200',
      descripcion: 'EXTRACCIÓN DE MADERA',
    ),
    ActividadEconomica(
      codigo: '02300',
      descripcion: 'RECOLECCIÓN DE PRODUCTOS DIFERENTES A LA MADERA',
    ),
    ActividadEconomica(
      codigo: '02400',
      descripcion: 'SERVICIOS DE APOYO A LA SILVICULTURA',
    ),
    
    // PESCA Y ACUICULTURA
    ActividadEconomica(
      codigo: '03110',
      descripcion: 'PESCA MARÍTIMA DE ALTURA Y COSTERA',
    ),
    ActividadEconomica(
      codigo: '03120',
      descripcion: 'PESCA DE AGUA DULCE',
    ),
    ActividadEconomica(
      codigo: '03210',
      descripcion: 'ACUICULTURA MARÍTIMA',
    ),
    ActividadEconomica(
      codigo: '03220',
      descripcion: 'ACUICULTURA DE AGUA DULCE',
    ),
    ActividadEconomica(
      codigo: '03300',
      descripcion: 'SERVICIOS DE APOYO A LA PESCA Y ACUICULTURA',
    ),
    
    // EXTRACCIÓN CARBÓN DE PIEDRA Y LIGNITO
    ActividadEconomica(
      codigo: '05100',
      descripcion: 'EXTRACCIÓN DE HULLA',
    ),
    ActividadEconomica(
      codigo: '05200',
      descripcion: 'EXTRACCIÓN Y AGLOMERACIÓN DE LIGNITO',
    ),
    
    // EXTRACCIÓN DE PETRÓLEO CRUDO Y GAS NATURAL
    ActividadEconomica(
      codigo: '06100',
      descripcion: 'EXTRACCIÓN DE PETRÓLEO CRUDO',
    ),
    ActividadEconomica(
      codigo: '06200',
      descripcion: 'EXTRACCIÓN DE GAS NATURAL',
    ),
    
    // EXTRACCIÓN DE MINERALES METALÍFEROS
    ActividadEconomica(
      codigo: '07100',
      descripcion: 'EXTRACCIÓN DE MINERALES DE HIERRO',
    ),
    ActividadEconomica(
      codigo: '07210',
      descripcion: 'EXTRACCIÓN DE MINERALES DE URANIO Y TORIO',
    ),
    ActividadEconomica(
      codigo: '07290',
      descripcion: 'EXTRACCIÓN DE MINERALES METALÍFEROS NO FERROSOS',
    ),
    
    // EXPLOTACIÓN DE OTRAS MINAS Y CANTERAS
    ActividadEconomica(
      codigo: '08100',
      descripcion: 'EXTRACCIÓN DE PIEDRA, ARENA Y ARCILLA',
    ),
    ActividadEconomica(
      codigo: '08910',
      descripcion: 'EXTRACCIÓN DE MINERALES PARA LA FABRICACIÓN DE ABONOS Y PRODUCTOS QUÍMICOS',
    ),
    ActividadEconomica(
      codigo: '08920',
      descripcion: 'EXTRACCIÓN Y AGLOMERACIÓN DE TURBA',
    ),
    ActividadEconomica(
      codigo: '08930',
      descripcion: 'EXTRACCIÓN DE SAL',
    ),
    ActividadEconomica(
      codigo: '08990',
      descripcion: 'EXPLOTACIÓN DE OTRAS MINAS Y CANTERAS NCP',
    ),
    
    // ACTIVIDADES DE SERVICIOS DE APOYO A LA EXPLOTACIÓN DE MINAS Y CANTERAS
    ActividadEconomica(
      codigo: '09100',
      descripcion: 'ACTIVIDADES DE APOYO A LA EXTRACCIÓN DE PETRÓLEO Y GAS NATURAL',
    ),
    ActividadEconomica(
      codigo: '09900',
      descripcion: 'ACTIVIDADES DE APOYO A LA EXPLOTACIÓN DE MINAS Y CANTERAS',
    ),
    
    // ELABORACIÓN DE PRODUCTOS ALIMENTICIOS
    ActividadEconomica(
      codigo: '10101',
      descripcion: 'SERVICIO DE RASTROS Y MATADEROS DE BOVINOS Y PORCINOS',
    ),
    ActividadEconomica(
      codigo: '10102',
      descripcion: 'MATANZA Y PROCESAMIENTO DE BOVINOS Y PORCINOS',
    ),
    ActividadEconomica(
      codigo: '10103',
      descripcion: 'MATANZA Y PROCESAMIENTOS DE AVES DE CORRAL',
    ),
    ActividadEconomica(
      codigo: '10104',
      descripcion: 'ELABORACIÓN Y CONSERVACIÓN DE EMBUTIDOS Y TRIPAS NATURALES',
    ),
    ActividadEconomica(
      codigo: '10105',
      descripcion: 'SERVICIOS DE CONSERVACIÓN Y EMPAQUE DE CARNES',
    ),
    ActividadEconomica(
      codigo: '10106',
      descripcion: 'ELABORACIÓN Y CONSERVACIÓN DE GRASAS Y ACEITES ANIMALES',
    ),
    ActividadEconomica(
      codigo: '10107',
      descripcion: 'SERVICIOS DE MOLIENDA DE CARNE',
    ),
    ActividadEconomica(
      codigo: '10108',
      descripcion: 'ELABORACIÓN DE PRODUCTOS DE CARNE NCP',
    ),
    ActividadEconomica(
      codigo: '10201',
      descripcion: 'PROCESAMIENTO Y CONSERVACIÓN DE PESCADO, CRUSTÁCEOS Y MOLUSCOS',
    ),
    ActividadEconomica(
      codigo: '10209',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE PESCADO NCP',
    ),
    ActividadEconomica(
      codigo: '10301',
      descripcion: 'ELABORACIÓN DE JUGOS DE FRUTAS Y HORTALIZAS',
    ),
    ActividadEconomica(
      codigo: '10302',
      descripcion: 'ELABORACIÓN Y ENVASE DE JALEAS, MERMELADAS Y FRUTAS DESHIDRATADAS',
    ),
    ActividadEconomica(
      codigo: '10309',
      descripcion: 'ELABORACIÓN DE PRODUCTOS DE FRUTAS Y HORTALIZAS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '10401',
      descripcion: 'FABRICACIÓN DE ACEITES Y GRASAS VEGETALES Y ANIMALES COMESTIBLES',
    ),
    ActividadEconomica(
      codigo: '10402',
      descripcion: 'FABRICACIÓN DE ACEITES Y GRASAS VEGETALES Y ANIMALES NO COMESTIBLES',
    ),
    ActividadEconomica(
      codigo: '10409',
      descripcion: 'SERVICIO DE MAQUILADO DE ACEITES',
    ),
    ActividadEconomica(
      codigo: '10501',
      descripcion: 'FABRICACIÓN DE PRODUCTOS LÁCTEOS EXCEPTO SORBETES Y QUESOS SUSTITUTOS',
    ),
    ActividadEconomica(
      codigo: '10502',
      descripcion: 'FABRICACIÓN DE SORBETES Y HELADOS',
    ),
    ActividadEconomica(
      codigo: '10503',
      descripcion: 'FABRICACIÓN DE QUESOS',
    ),
    ActividadEconomica(
      codigo: '10611',
      descripcion: 'MOLIENDA DE CEREALES',
    ),
    ActividadEconomica(
      codigo: '10612',
      descripcion: 'ELABORACIÓN DE CEREALES PARA EL DESAYUNO Y SIMILARES',
    ),
    ActividadEconomica(
      codigo: '10613',
      descripcion: 'SERVICIOS DE BENEFICIADO DE PRODUCTOS AGRÍCOLAS NCP (EXCLUYE BENEFICIO DE AZÚCAR RAMA 1072 Y BENEFICIO DE CAFÉ RAMA 0163)',
    ),
    ActividadEconomica(
      codigo: '10621',
      descripcion: 'FABRICACIÓN DE ALMIDÓN',
    ),
    ActividadEconomica(
      codigo: '10628',
      descripcion: 'SERVICIO DE MOLIENDA DE MAÍZ HÚMEDO MOLINO PARA NIXTAMAL',
    ),
    ActividadEconomica(
      codigo: '10711',
      descripcion: 'ELABORACIÓN DE TORTILLAS',
    ),
    ActividadEconomica(
      codigo: '10712',
      descripcion: 'FABRICACIÓN DE PAN, GALLETAS Y BARQUILLOS',
    ),
    ActividadEconomica(
      codigo: '10713',
      descripcion: 'FABRICACIÓN DE REPOSTERÍA',
    ),
    ActividadEconomica(
      codigo: '10721',
      descripcion: 'INGENIOS AZUCAREROS',
    ),
    ActividadEconomica(
      codigo: '10722',
      descripcion: 'MOLIENDA DE CAÑA DE AZÚCAR PARA LA ELABORACIÓN DE DULCES',
    ),
    ActividadEconomica(
      codigo: '10723',
      descripcion: 'ELABORACIÓN DE JARABES DE AZÚCAR Y OTROS SIMILARES',
    ),
    ActividadEconomica(
      codigo: '10724',
      descripcion: 'MAQUILADO DE AZÚCAR DE CAÑA',
    ),
    ActividadEconomica(
      codigo: '10730',
      descripcion: 'FABRICACIÓN DE CACAO, CHOCOLATES Y PRODUCTOS DE CONFITERÍA',
    ),
    ActividadEconomica(
      codigo: '10740',
      descripcion: 'ELABORACIÓN DE MACARRONES, FIDEOS, Y PRODUCTOS FARINÁCEOS SIMILARES',
    ),
    ActividadEconomica(
      codigo: '10750',
      descripcion: 'ELABORACIÓN DE COMIDAS Y PLATOS PREPARADOS PARA LA REVENTA EN LOCALES Y/O PARA EXPORTACIÓN',
    ),
    ActividadEconomica(
      codigo: '10791',
      descripcion: 'ELABORACIÓN DE PRODUCTOS DE CAFÉ',
    ),
    ActividadEconomica(
      codigo: '10792',
      descripcion: 'ELABORACIÓN DE ESPECIES, SAZONADORES Y CONDIMENTOS',
    ),
    ActividadEconomica(
      codigo: '10793',
      descripcion: 'ELABORACIÓN DE SOPAS, CREMAS Y CONSUMÉ',
    ),
    ActividadEconomica(
      codigo: '10794',
      descripcion: 'FABRICACIÓN DE BOCADILLOS TOSTADOS Y/O FRITOS',
    ),
    ActividadEconomica(
      codigo: '10799',
      descripcion: 'ELABORACIÓN DE PRODUCTOS ALIMENTICIOS NCP',
    ),
    ActividadEconomica(
      codigo: '10800',
      descripcion: 'ELABORACIÓN DE ALIMENTOS PREPARADOS PARA ANIMALES',
    ),
    
    // ELABORACIÓN DE BEBIDAS
    ActividadEconomica(
      codigo: '11012',
      descripcion: 'FABRICACIÓN DE AGUARDIENTE Y LICORES',
    ),
    ActividadEconomica(
      codigo: '11020',
      descripcion: 'ELABORACIÓN DE VINOS',
    ),
    ActividadEconomica(
      codigo: '11030',
      descripcion: 'FABRICACIÓN DE CERVEZA',
    ),
    ActividadEconomica(
      codigo: '11041',
      descripcion: 'FABRICACIÓN DE AGUAS GASEOSAS',
    ),
    ActividadEconomica(
      codigo: '11042',
      descripcion: 'FABRICACIÓN Y ENVASADO DE AGUA',
    ),
    ActividadEconomica(
      codigo: '11043',
      descripcion: 'ELABORACIÓN DE REFRESCOS',
    ),
    ActividadEconomica(
      codigo: '11048',
      descripcion: 'MAQUILADO DE AGUAS GASEOSAS',
    ),
    ActividadEconomica(
      codigo: '11049',
      descripcion: 'ELABORACIÓN DE BEBIDAS NO ALCOHÓLICAS',
    ),
    
    // ELABORACIÓN DE PRODUCTOS DE TABACO
    ActividadEconomica(
      codigo: '12000',
      descripcion: 'ELABORACIÓN DE PRODUCTOS DE TABACO',
    ),
    
    // FABRICACIÓN DE PRODUCTOS TEXTILES
    ActividadEconomica(
      codigo: '13111',
      descripcion: 'PREPARACIÓN DE FIBRAS TEXTILES',
    ),
    ActividadEconomica(
      codigo: '13112',
      descripcion: 'FABRICACIÓN DE HILADOS',
    ),
    ActividadEconomica(
      codigo: '13120',
      descripcion: 'FABRICACIÓN DE TELAS',
    ),
    ActividadEconomica(
      codigo: '13130',
      descripcion: 'ACABADO DE PRODUCTOS TEXTILES',
    ),
    ActividadEconomica(
      codigo: '13910',
      descripcion: 'FABRICACIÓN DE TEJIDOS DE PUNTO Y GANCHILLO',
    ),
    ActividadEconomica(
      codigo: '13921',
      descripcion: 'FABRICACIÓN DE PRODUCTOS TEXTILES PARA EL HOGAR',
    ),
    ActividadEconomica(
      codigo: '13922',
      descripcion: 'SACOS, BOLSAS Y OTROS ARTÍCULOS TEXTILES',
    ),
    ActividadEconomica(
      codigo: '13929',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS CONFECCIONADOS CON MATERIALES TEXTILES, EXCEPTO PRENDAS DE VESTIR N.C.P',
    ),
    ActividadEconomica(
      codigo: '13930',
      descripcion: 'FABRICACIÓN DE TAPICES Y ALFOMBRAS',
    ),
    ActividadEconomica(
      codigo: '13941',
      descripcion: 'FABRICACIÓN DE CUERDAS DE HENEQUÉN Y OTRAS FIBRAS NATURALES (LAZOS, PITAS)',
    ),
    ActividadEconomica(
      codigo: '13942',
      descripcion: 'FABRICACIÓN DE REDES DE DIVERSOS MATERIALES',
    ),
    ActividadEconomica(
      codigo: '13948',
      descripcion: 'MAQUILADO DE PRODUCTOS TRENZABLES DE CUALQUIER MATERIAL (PETATES, SILLAS, ETC.)',
    ),
    ActividadEconomica(
      codigo: '13991',
      descripcion: 'FABRICACIÓN DE ADORNOS, ETIQUETAS Y OTROS ARTÍCULOS PARA PRENDAS DE VESTIR',
    ),
    ActividadEconomica(
      codigo: '13992',
      descripcion: 'SERVICIO DE BORDADOS EN ARTÍCULOS Y PRENDAS DE TELA',
    ),
    ActividadEconomica(
      codigo: '13999',
      descripcion: 'FABRICACIÓN DE PRODUCTOS TEXTILES NCP',
    ),
    
    // FABRICACIÓN DE PRENDAS DE VESTIR
    ActividadEconomica(
      codigo: '14101',
      descripcion: 'FABRICACIÓN DE ROPA INTERIOR, PARA DORMIR Y SIMILARES',
    ),
    ActividadEconomica(
      codigo: '14102',
      descripcion: 'FABRICACIÓN DE ROPA PARA NIÑOS',
    ),
    ActividadEconomica(
      codigo: '14103',
      descripcion: 'FABRICACIÓN DE PRENDAS DE VESTIR PARA AMBOS SEXOS',
    ),
    ActividadEconomica(
      codigo: '14104',
      descripcion: 'CONFECCIÓN DE PRENDAS A MEDIDA',
    ),
    ActividadEconomica(
      codigo: '14105',
      descripcion: 'FABRICACIÓN DE PRENDAS DE VESTIR PARA DEPORTES',
    ),
    ActividadEconomica(
      codigo: '14106',
      descripcion: 'ELABORACIÓN DE ARTESANÍAS DE USO PERSONAL CONFECCIONADAS ESPECIALMENTE DE MATERIALES TEXTILES',
    ),
    ActividadEconomica(
      codigo: '14108',
      descripcion: 'MAQUILADO DE PRENDAS DE VESTIR, ACCESORIOS Y OTROS',
    ),
    ActividadEconomica(
      codigo: '14109',
      descripcion: 'FABRICACIÓN DE PRENDAS Y ACCESORIOS DE VESTIR N.C.P.',
    ),
    ActividadEconomica(
      codigo: '14200',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS DE PIEL',
    ),
    ActividadEconomica(
      codigo: '14301',
      descripcion: 'FABRICACIÓN DE CALCETINES, CALCETAS, MEDIAS (PANTY HOUSE) Y OTROS SIMILARES',
    ),
    ActividadEconomica(
      codigo: '14302',
      descripcion: 'FABRICACIÓN DE ROPA INTERIOR DE TEJIDO DE PUNTO',
    ),
    ActividadEconomica(
      codigo: '14309',
      descripcion: 'FABRICACIÓN DE PRENDAS DE VESTIR DE TEJIDO DE PUNTO NCP',
    ),
    
    // FABRICACIÓN DE CUEROS Y PRODUCTOS CONEXOS
    ActividadEconomica(
      codigo: '15110',
      descripcion: 'CURTIDO Y ADOBO DE CUEROS; ADOBO Y TEÑIDO DE PIELES',
    ),
    ActividadEconomica(
      codigo: '15121',
      descripcion: 'FABRICACIÓN DE MALETAS, BOLSOS DE MANO Y OTROS ARTÍCULOS DE MARROQUINERÍA',
    ),
    ActividadEconomica(
      codigo: '15122',
      descripcion: 'FABRICACIÓN DE MONTURAS, ACCESORIOS Y VAINAS TALABARTERÍA',
    ),
    ActividadEconomica(
      codigo: '15123',
      descripcion: 'FABRICACIÓN DE ARTESANÍAS PRINCIPALMENTE DE CUERO NATURAL Y SINTÉTICO',
    ),
    ActividadEconomica(
      codigo: '15128',
      descripcion: 'MAQUILADO DE ARTÍCULOS DE CUERO NATURAL, SINTÉTICO Y DE OTROS MATERIALES',
    ),
    ActividadEconomica(
      codigo: '15201',
      descripcion: 'FABRICACIÓN DE CALZADO',
    ),
    ActividadEconomica(
      codigo: '15202',
      descripcion: 'FABRICACIÓN DE PARTES Y ACCESORIOS DE CALZADO',
    ),
    ActividadEconomica(
      codigo: '15208',
      descripcion: 'MAQUILADO DE PARTES Y ACCESORIOS DE CALZADO',
    ),
    
    // PRODUCCIÓN DE MADERA Y FABRICACIÓN DE PRODUCTOS DE MADERA Y CORCHO EXCEPTO MUEBLES; FABRICACIÓN DE ARTÍCULOS DE PAJA Y DE MATERIALES TRENZABLES
    ActividadEconomica(
      codigo: '16100',
      descripcion: 'ASERRADERO Y ACEPILLADURA DE MADERA',
    ),
    ActividadEconomica(
      codigo: '16210',
      descripcion: 'FABRICACIÓN DE MADERA LAMINADA, TERCIADA, ENCHAPADA Y CONTRACHAPADA, PANELES PARA LA CONSTRUCCIÓN',
    ),
    ActividadEconomica(
      codigo: '16220',
      descripcion: 'FABRICACIÓN DE PARTES Y PIEZAS DE CARPINTERÍA PARA EDIFICIOS Y CONSTRUCCIONES',
    ),
    ActividadEconomica(
      codigo: '16230',
      descripcion: 'FABRICACIÓN DE ENVASES Y RECIPIENTES DE MADERA',
    ),
    ActividadEconomica(
      codigo: '16292',
      descripcion: 'FABRICACIÓN DE ARTESANÍAS DE MADERA, SEMILLAS, MATERIALES TRENZABLES',
    ),
    ActividadEconomica(
      codigo: '16299',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE MADERA, CORCHO, PAJA Y MATERIALES TRENZABLES NCP',
    ),
    
    // FABRICACIÓN DE PAPEL Y DE PRODUCTOS DE PAPEL
    ActividadEconomica(
      codigo: '17010',
      descripcion: 'FABRICACIÓN DE PASTA DE MADERA, PAPEL Y CARTÓN',
    ),
    ActividadEconomica(
      codigo: '17020',
      descripcion: 'FABRICACIÓN DE PAPEL Y CARTÓN ONDULADO Y ENVASES DE PAPEL Y CARTÓN',
    ),
    ActividadEconomica(
      codigo: '17091',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS DE PAPEL Y CARTÓN DE USO PERSONAL Y DOMÉSTICO',
    ),
    ActividadEconomica(
      codigo: '17092',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE PAPEL NCP',
    ),
    
    // IMPRESIÓN Y REPRODUCCIÓN DE GRABACIONES
    ActividadEconomica(
      codigo: '18110',
      descripcion: 'IMPRESIÓN',
    ),
    ActividadEconomica(
      codigo: '18120',
      descripcion: 'SERVICIOS RELACIONADOS CON LA IMPRESIÓN',
    ),
    ActividadEconomica(
      codigo: '18200',
      descripcion: 'REPRODUCCIÓN DE GRABACIONES',
    ),
    
    // FABRICACIÓN DE COQUE Y DE PRODUCTOS DE LA REFINACIÓN DE PETRÓLEO
    ActividadEconomica(
      codigo: '19100',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE HORNOS DE COQUE',
    ),
    ActividadEconomica(
      codigo: '19201',
      descripcion: 'FABRICACIÓN DE COMBUSTIBLE',
    ),
    ActividadEconomica(
      codigo: '19202',
      descripcion: 'FABRICACIÓN DE ACEITES Y LUBRICANTES',
    ),
    
    // FABRICACIÓN DE SUSTANCIAS Y PRODUCTOS QUÍMICOS
    ActividadEconomica(
      codigo: '20111',
      descripcion: 'FABRICACIÓN DE MATERIAS PRIMAS PARA LA FABRICACIÓN DE COLORANTES',
    ),
    ActividadEconomica(
      codigo: '20112',
      descripcion: 'FABRICACIÓN DE MATERIALES CURTIENTES',
    ),
    ActividadEconomica(
      codigo: '20113',
      descripcion: 'FABRICACIÓN DE GASES INDUSTRIALES',
    ),
    ActividadEconomica(
      codigo: '20114',
      descripcion: 'FABRICACIÓN DE ALCOHOL ETÍLICO',
    ),
    ActividadEconomica(
      codigo: '20119',
      descripcion: 'FABRICACIÓN DE SUSTANCIAS QUÍMICAS BÁSICAS',
    ),
    ActividadEconomica(
      codigo: '20120',
      descripcion: 'FABRICACIÓN DE ABONOS Y FERTILIZANTES',
    ),
    ActividadEconomica(
      codigo: '20130',
      descripcion: 'FABRICACIÓN DE PLÁSTICO Y CAUCHO EN FORMAS PRIMARIAS',
    ),
    ActividadEconomica(
      codigo: '20210',
      descripcion: 'FABRICACIÓN DE PLAGUICIDAS Y OTROS PRODUCTOS QUÍMICOS DE USO AGROPECUARIO',
    ),
    ActividadEconomica(
      codigo: '20220',
      descripcion: 'FABRICACIÓN DE PINTURAS, BARNICES Y PRODUCTOS DE REVESTIMIENTO SIMILARES; TINTAS DE IMPRENTA Y MASILLAS',
    ),
    ActividadEconomica(
      codigo: '20231',
      descripcion: 'FABRICACIÓN DE JABONES, DETERGENTES Y SIMILARES PARA LIMPIEZA',
    ),
    ActividadEconomica(
      codigo: '20232',
      descripcion: 'FABRICACIÓN DE PERFUMES, COSMÉTICOS Y PRODUCTOS DE HIGIENE Y CUIDADO PERSONAL, INCLUYENDO TINTES, CHAMPÚ, ETC.',
    ),
    ActividadEconomica(
      codigo: '20291',
      descripcion: 'FABRICACIÓN DE TINTAS Y COLORES PARA ESCRIBIR Y PINTAR; FABRICACIÓN DE CINTAS PARA IMPRESORAS',
    ),
    ActividadEconomica(
      codigo: '20292',
      descripcion: 'FABRICACIÓN DE PRODUCTOS PIROTÉCNICOS, EXPLOSIVOS Y MUNICIONES',
    ),
    ActividadEconomica(
      codigo: '20299',
      descripcion: 'FABRICACIÓN DE PRODUCTOS QUÍMICOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '20300',
      descripcion: 'FABRICACIÓN DE FIBRAS ARTIFICIALES',
    ),
    
    // FABRICACIÓN DE PRODUCTOS FARMACÉUTICOS, SUSTANCIAS QUÍMICAS MEDICINALES Y PRODUCTOS BOTÁNICOS DE USO FARMACÉUTICO
    ActividadEconomica(
      codigo: '21001',
      descripcion: 'MANUFACTURA DE PRODUCTOS FARMACÉUTICOS, SUSTANCIAS QUÍMICAS Y PRODUCTOS BOTÁNICOS',
    ),
    ActividadEconomica(
      codigo: '21008',
      descripcion: 'MAQUILADO DE MEDICAMENTOS',
    ),
    
    // FABRICACIÓN DE PRODUCTOS DE CAUCHO Y PLÁSTICO
    ActividadEconomica(
      codigo: '22110',
      descripcion: 'FABRICACIÓN DE CUBIERTAS Y CÁMARAS; RENOVACIÓN Y RECAUCHUTADO DE CUBIERTAS',
    ),
    ActividadEconomica(
      codigo: '22190',
      descripcion: 'FABRICACIÓN DE OTROS PRODUCTOS DE CAUCHO',
    ),
    ActividadEconomica(
      codigo: '22201',
      descripcion: 'FABRICACIÓN DE ENVASES PLÁSTICOS',
    ),
    ActividadEconomica(
      codigo: '22202',
      descripcion: 'FABRICACIÓN DE PRODUCTOS PLÁSTICOS PARA USO PERSONAL O DOMÉSTICO',
    ),
    ActividadEconomica(
      codigo: '22208',
      descripcion: 'MAQUILA DE PLÁSTICOS',
    ),
    ActividadEconomica(
      codigo: '22209',
      descripcion: 'FABRICACIÓN DE PRODUCTOS PLÁSTICOS N.C.P.',
    ),
    
    // FABRICACIÓN DE PRODUCTOS MINERALES NO METÁLICOS
    ActividadEconomica(
      codigo: '23101',
      descripcion: 'FABRICACIÓN DE VIDRIO',
    ),
    ActividadEconomica(
      codigo: '23102',
      descripcion: 'FABRICACIÓN DE RECIPIENTES Y ENVASES DE VIDRIO',
    ),
    ActividadEconomica(
      codigo: '23108',
      descripcion: 'SERVICIO DE MAQUILADO',
    ),
    ActividadEconomica(
      codigo: '23109',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE VIDRIO NCP',
    ),
    ActividadEconomica(
      codigo: '23910',
      descripcion: 'FABRICACIÓN DE PRODUCTOS REFRACTARIOS',
    ),
    ActividadEconomica(
      codigo: '23920',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE ARCILLA PARA LA CONSTRUCCIÓN',
    ),
    ActividadEconomica(
      codigo: '23931',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE CERÁMICA Y PORCELANA NO REFRACTARIA',
    ),
    ActividadEconomica(
      codigo: '23932',
      descripcion: 'FABRICACIÓN DE PRODUCTOS DE CERÁMICA Y PORCELANA NCP',
    ),
    ActividadEconomica(
      codigo: '23940',
      descripcion: 'FABRICACIÓN DE CEMENTO, CAL Y YESO',
    ),
    ActividadEconomica(
      codigo: '23950',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS DE HORMIGÓN, CEMENTO Y YESO',
    ),
    ActividadEconomica(
      codigo: '23960',
      descripcion: 'CORTE, TALLADO Y ACABADO DE LA PIEDRA',
    ),
    ActividadEconomica(
      codigo: '23990',
      descripcion: 'FABRICACIÓN DE PRODUCTOS MINERALES NO METÁLICOS NCP',
    ),
    
    // FABRICACIÓN DE METALES COMUNES
    ActividadEconomica(
      codigo: '24100',
      descripcion: 'INDUSTRIAS BÁSICAS DE HIERRO Y ACERO',
    ),
    ActividadEconomica(
      codigo: '24200',
      descripcion: 'FABRICACIÓN DE PRODUCTOS PRIMARIOS DE METALES PRECIOSOS Y METALES NO FERROSOS',
    ),
    ActividadEconomica(
      codigo: '24310',
      descripcion: 'FUNDICIÓN DE HIERRO Y ACERO',
    ),
    ActividadEconomica(
      codigo: '24320',
      descripcion: 'FUNDICIÓN DE METALES NO FERROSOS',
    ),
    
    // FABRICACIÓN DE PRODUCTOS DERIVADOS DE METAL, EXCEPTO MAQUINARIA Y EQUIPO
    ActividadEconomica(
      codigo: '25111',
      descripcion: 'FABRICACIÓN DE PRODUCTOS METÁLICOS PARA USO ESTRUCTURAL',
    ),
    ActividadEconomica(
      codigo: '25118',
      descripcion: 'SERVICIO DE MAQUILA PARA LA FABRICACIÓN DE ESTRUCTURAS METÁLICAS',
    ),
    ActividadEconomica(
      codigo: '25120',
      descripcion: 'FABRICACIÓN DE TANQUES, DEPÓSITOS Y RECIPIENTES DE METAL',
    ),
    ActividadEconomica(
      codigo: '25130',
      descripcion: 'FABRICACIÓN DE GENERADORES DE VAPOR, EXCEPTO CALDERAS DE AGUA CALIENTE PARA CALEFACCIÓN CENTRAL',
    ),
    ActividadEconomica(
      codigo: '25200',
      descripcion: 'FABRICACIÓN DE ARMAS Y MUNICIONES',
    ),
    ActividadEconomica(
      codigo: '25910',
      descripcion: 'FORJADO, PRENSADO, ESTAMPADO Y LAMINADO DE METALES; PULVIMETALURGIA',
    ),
    ActividadEconomica(
      codigo: '25920',
      descripcion: 'TRATAMIENTO Y REVESTIMIENTO DE METALES',
    ),
    ActividadEconomica(
      codigo: '25930',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS DE CUCHILLERÍA, HERRAMIENTAS DE MANO Y ARTÍCULOS DE FERRETERÍA',
    ),
    ActividadEconomica(
      codigo: '25991',
      descripcion: 'FABRICACIÓN DE ENVASES Y ARTÍCULOS CONEXOS DE METAL',
    ),
    ActividadEconomica(
      codigo: '25992',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS METÁLICOS DE USO PERSONAL Y/O DOMÉSTICO',
    ),
    ActividadEconomica(
      codigo: '25999',
      descripcion: 'FABRICACIÓN DE PRODUCTOS ELABORADOS DE METAL NCP',
    ),
    
    // FABRICACIÓN DE PRODUCTOS DE INFORMÁTICA, ELECTRÓNICA Y ÓPTICA
    ActividadEconomica(
      codigo: '26100',
      descripcion: 'FABRICACIÓN DE COMPONENTES ELECTRÓNICOS',
    ),
    ActividadEconomica(
      codigo: '26200',
      descripcion: 'FABRICACIÓN DE COMPUTADORAS Y EQUIPO CONEXO',
    ),
    ActividadEconomica(
      codigo: '26300',
      descripcion: 'FABRICACIÓN DE EQUIPO DE COMUNICACIONES',
    ),
    ActividadEconomica(
      codigo: '26400',
      descripcion: 'FABRICACIÓN DE APARATOS ELECTRÓNICOS DE CONSUMO PARA AUDIO, VIDEO RADIO Y TELEVISIÓN',
    ),
    ActividadEconomica(
      codigo: '26510',
      descripcion: 'FABRICACIÓN DE INSTRUMENTOS Y APARATOS PARA MEDIR, VERIFICAR, ENSAYAR, NAVEGAR Y DE CONTROL DE PROCESOS INDUSTRIALES',
    ),
    ActividadEconomica(
      codigo: '26520',
      descripcion: 'FABRICACIÓN DE RELOJES Y PIEZAS DE RELOJES',
    ),
    ActividadEconomica(
      codigo: '26600',
      descripcion: 'FABRICACIÓN DE EQUIPO MÉDICO DE IRRADIACIÓN Y EQUIPO ELECTRÓNICO DE USO MÉDICO Y TERAPÉUTICO',
    ),
    ActividadEconomica(
      codigo: '26700',
      descripcion: 'FABRICACIÓN DE INSTRUMENTOS DE ÓPTICA Y EQUIPO FOTOGRÁFICO',
    ),
    ActividadEconomica(
      codigo: '26800',
      descripcion: 'FABRICACIÓN DE MEDIOS MAGNÉTICOS Y ÓPTICOS',
    ),
    
    // FABRICACIÓN DE EQUIPO ELÉCTRICO
    ActividadEconomica(
      codigo: '27100',
      descripcion: 'FABRICACIÓN DE MOTORES, GENERADORES, TRANSFORMADORES ELÉCTRICOS, APARATOS DE DISTRIBUCIÓN Y CONTROL DE ELECTRICIDAD',
    ),
    ActividadEconomica(
      codigo: '27200',
      descripcion: 'FABRICACIÓN DE PILAS, BATERÍAS Y ACUMULADORES',
    ),
    ActividadEconomica(
      codigo: '27310',
      descripcion: 'FABRICACIÓN DE CABLES DE FIBRA ÓPTICA',
    ),
    ActividadEconomica(
      codigo: '27320',
      descripcion: 'FABRICACIÓN DE OTROS HILOS Y CABLES ELÉCTRICOS',
    ),
    ActividadEconomica(
      codigo: '27330',
      descripcion: 'FABRICACIÓN DE DISPOSITIVOS DE CABLEADOS',
    ),
    ActividadEconomica(
      codigo: '27400',
      descripcion: 'FABRICACIÓN DE EQUIPO ELÉCTRICO DE ILUMINACIÓN',
    ),
    ActividadEconomica(
      codigo: '27500',
      descripcion: 'FABRICACIÓN DE APARATOS DE USO DOMÉSTICO',
    ),
    ActividadEconomica(
      codigo: '27900',
      descripcion: 'FABRICACIÓN DE OTROS TIPOS DE EQUIPO ELÉCTRICO',
    ),
    
    // FABRICACIÓN DE MAQUINARIA Y EQUIPO NCP
    ActividadEconomica(
      codigo: '28110',
      descripcion: 'FABRICACIÓN DE MOTORES Y TURBINAS, EXCEPTO MOTORES PARA AERONAVES, VEHÍCULOS AUTOMOTORES Y MOTOCICLETAS',
    ),
    ActividadEconomica(
      codigo: '28120',
      descripcion: 'FABRICACIÓN DE EQUIPO HIDRÁULICO',
    ),
    ActividadEconomica(
      codigo: '28130',
      descripcion: 'FABRICACIÓN DE OTRAS BOMBAS, COMPRESORES, GRIFOS Y VÁLVULAS',
    ),
    ActividadEconomica(
      codigo: '28140',
      descripcion: 'FABRICACIÓN DE COJINETES, ENGRANAJES, TRENES DE ENGRANAJES Y PIEZAS DE TRANSMISIÓN',
    ),
    ActividadEconomica(
      codigo: '28150',
      descripcion: 'FABRICACIÓN DE HORNOS Y QUEMADORES',
    ),
    ActividadEconomica(
      codigo: '28160',
      descripcion: 'FABRICACIÓN DE EQUIPO DE ELEVACIÓN Y MANIPULACIÓN',
    ),
    ActividadEconomica(
      codigo: '28170',
      descripcion: 'FABRICACIÓN DE MAQUINARIA Y EQUIPO DE OFICINA',
    ),
    ActividadEconomica(
      codigo: '28180',
      descripcion: 'FABRICACIÓN DE HERRAMIENTAS MANUALES',
    ),
    ActividadEconomica(
      codigo: '28190',
      descripcion: 'FABRICACIÓN DE OTROS TIPOS DE MAQUINARIA DE USO GENERAL',
    ),
    ActividadEconomica(
      codigo: '28210',
      descripcion: 'FABRICACIÓN DE MAQUINARIA AGROPECUARIA Y FORESTAL',
    ),
    ActividadEconomica(
      codigo: '28220',
      descripcion: 'FABRICACIÓN DE MÁQUINAS PARA CONFORMAR METALES Y MAQUINARIA HERRAMIENTA',
    ),
    ActividadEconomica(
      codigo: '28230',
      descripcion: 'FABRICACIÓN DE MAQUINARIA METALÚRGICA',
    ),
    ActividadEconomica(
      codigo: '28240',
      descripcion: 'FABRICACIÓN DE MAQUINARIA PARA LA EXPLOTACIÓN DE MINAS Y CANTERAS Y PARA OBRAS DE CONSTRUCCIÓN',
    ),
    ActividadEconomica(
      codigo: '28250',
      descripcion: 'FABRICACIÓN DE MAQUINARIA PARA LA ELABORACIÓN DE ALIMENTOS, BEBIDAS Y TABACO',
    ),
    ActividadEconomica(
      codigo: '28260',
      descripcion: 'FABRICACIÓN DE MAQUINARIA PARA LA ELABORACIÓN DE PRODUCTOS TEXTILES, PRENDAS DE VESTIR Y CUEROS',
    ),
    ActividadEconomica(
      codigo: '28291',
      descripcion: 'FABRICACIÓN DE MÁQUINAS PARA IMPRENTA',
    ),
    ActividadEconomica(
      codigo: '28299',
      descripcion: 'FABRICACIÓN DE MAQUINARIA DE USO ESPECIAL NCP',
    ),
    
    // FABRICACIÓN DE VEHÍCULOS AUTOMOTORES, REMOLQUES Y SEMIRREMOLQUES
    ActividadEconomica(
      codigo: '29100',
      descripcion: 'FABRICACIÓN VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '29200',
      descripcion: 'FABRICACIÓN DE CARROCERÍAS PARA VEHÍCULOS AUTOMOTORES; FABRICACIÓN DE REMOLQUES Y SEMIRREMOLQUES',
    ),
    ActividadEconomica(
      codigo: '29300',
      descripcion: 'FABRICACIÓN DE PARTES, PIEZAS Y ACCESORIOS PARA VEHÍCULOS AUTOMOTORES',
    ),
    
    // FABRICACIÓN DE OTROS TIPOS DE EQUIPO DE TRANSPORTE
    ActividadEconomica(
      codigo: '30110',
      descripcion: 'FABRICACIÓN DE BUQUES',
    ),
    ActividadEconomica(
      codigo: '30120',
      descripcion: 'CONSTRUCCIÓN Y REPARACIÓN DE EMBARCACIONES DE RECREO',
    ),
    ActividadEconomica(
      codigo: '30200',
      descripcion: 'FABRICACIÓN DE LOCOMOTORAS Y DE MATERIAL RODANTE',
    ),
    ActividadEconomica(
      codigo: '30300',
      descripcion: 'FABRICACIÓN DE AERONAVES Y NAVES ESPACIALES',
    ),
    ActividadEconomica(
      codigo: '30400',
      descripcion: 'FABRICACIÓN DE VEHÍCULOS MILITARES DE COMBATE',
    ),
    ActividadEconomica(
      codigo: '30910',
      descripcion: 'FABRICACIÓN DE MOTOCICLETAS',
    ),
    ActividadEconomica(
      codigo: '30920',
      descripcion: 'FABRICACIÓN DE BICICLETAS Y SILLONES DE RUEDAS PARA INVÁLIDOS',
    ),
    ActividadEconomica(
      codigo: '30990',
      descripcion: 'FABRICACIÓN DE EQUIPO DE TRANSPORTE NCP',
    ),
    
    // FABRICACIÓN DE MUEBLES
    ActividadEconomica(
      codigo: '31001',
      descripcion: 'FABRICACIÓN DE COLCHONES Y SOMIER',
    ),
    ActividadEconomica(
      codigo: '31002',
      descripcion: 'FABRICACIÓN DE MUEBLES Y OTROS PRODUCTOS DE MADERA A MEDIDA',
    ),
    ActividadEconomica(
      codigo: '31008',
      descripcion: 'SERVICIOS DE MAQUILADO DE MUEBLES',
    ),
    ActividadEconomica(
      codigo: '31009',
      descripcion: 'FABRICACIÓN DE MUEBLES NCP',
    ),
    
    // OTRAS INDUSTRIAS MANUFACTURERAS
    ActividadEconomica(
      codigo: '32110',
      descripcion: 'FABRICACIÓN DE JOYAS PLATERÍAS Y JOYERÍAS',
    ),
    ActividadEconomica(
      codigo: '32120',
      descripcion: 'FABRICACIÓN DE JOYAS DE IMITACIÓN (FANTASÍA) Y ARTÍCULOS CONEXOS',
    ),
    ActividadEconomica(
      codigo: '32200',
      descripcion: 'FABRICACIÓN DE INSTRUMENTOS MUSICALES',
    ),
    ActividadEconomica(
      codigo: '32301',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS DE DEPORTE',
    ),
    ActividadEconomica(
      codigo: '32308',
      descripcion: 'SERVICIO DE MAQUILA DE PRODUCTOS DEPORTIVOS',
    ),
    ActividadEconomica(
      codigo: '32401',
      descripcion: 'FABRICACIÓN DE JUEGOS DE MESA Y DE SALÓN',
    ),
    ActividadEconomica(
      codigo: '32402',
      descripcion: 'SERVICIO DE MAQUILADO DE JUGUETES Y JUEGOS',
    ),
    ActividadEconomica(
      codigo: '32409',
      descripcion: 'FABRICACIÓN DE JUEGOS Y JUGUETES N.C.P.',
    ),
    ActividadEconomica(
      codigo: '32500',
      descripcion: 'FABRICACIÓN DE INSTRUMENTOS Y MATERIALES MÉDICOS Y ODONTOLÓGICOS',
    ),
    ActividadEconomica(
      codigo: '32901',
      descripcion: 'FABRICACIÓN DE LÁPICES, BOLÍGRAFOS, SELLOS Y ARTÍCULOS DE LIBRERÍA EN GENERAL',
    ),
    ActividadEconomica(
      codigo: '32902',
      descripcion: 'FABRICACIÓN DE ESCOBAS, CEPILLOS, PINCELES Y SIMILARES',
    ),
    ActividadEconomica(
      codigo: '32903',
      descripcion: 'FABRICACIÓN DE ARTESANÍAS DE MATERIALES DIVERSOS',
    ),
    ActividadEconomica(
      codigo: '32904',
      descripcion: 'FABRICACIÓN DE ARTÍCULOS DE USO PERSONAL Y DOMÉSTICOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '32905',
      descripcion: 'FABRICACIÓN DE ACCESORIOS PARA LAS CONFECCIONES Y LA MARROQUINERÍA N.C.P.',
    ),
    ActividadEconomica(
      codigo: '32908',
      descripcion: 'SERVICIOS DE MAQUILA NCP',
    ),
    ActividadEconomica(
      codigo: '32909',
      descripcion: 'FABRICACIÓN DE PRODUCTOS MANUFACTURADOS N.C.P.',
    ),
    
    // REPARACIÓN E INSTALACIÓN DE MAQUINARIA Y EQUIPO
    ActividadEconomica(
      codigo: '33110',
      descripcion: 'REPARACIÓN Y MANTENIMIENTO DE PRODUCTOS ELABORADOS DE METAL',
    ),
    ActividadEconomica(
      codigo: '33120',
      descripcion: 'REPARACIÓN Y MANTENIMIENTO DE MAQUINARIA',
    ),
    ActividadEconomica(
      codigo: '33130',
      descripcion: 'REPARACIÓN Y MANTENIMIENTO DE EQUIPO ELECTRÓNICO Y ÓPTICO',
    ),
    ActividadEconomica(
      codigo: '33140',
      descripcion: 'REPARACIÓN Y MANTENIMIENTO DE EQUIPO ELÉCTRICO',
    ),
    ActividadEconomica(
      codigo: '33150',
      descripcion: 'REPARACIÓN Y MANTENIMIENTO DE EQUIPO DE TRANSPORTE, EXCEPTO VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '33190',
      descripcion: 'REPARACIÓN Y MANTENIMIENTO DE EQUIPOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '33200',
      descripcion: 'INSTALACIÓN DE MAQUINARIA Y EQUIPO INDUSTRIAL',
    ),
    
    // SUMINISTROS DE ELECTRICIDAD, GAS, VAPOR Y AIRE ACONDICIONADO
    ActividadEconomica(
      codigo: '35101',
      descripcion: 'GENERACIÓN DE ENERGÍA ELÉCTRICA',
    ),
    ActividadEconomica(
      codigo: '35102',
      descripcion: 'TRANSMISIÓN DE ENERGÍA ELÉCTRICA',
    ),
    ActividadEconomica(
      codigo: '35103',
      descripcion: 'DISTRIBUCIÓN DE ENERGÍA ELÉCTRICA',
    ),
    ActividadEconomica(
      codigo: '35200',
      descripcion: 'FABRICACIÓN DE GAS, DISTRIBUCIÓN DE COMBUSTIBLES GASEOSOS POR TUBERÍAS',
    ),
    ActividadEconomica(
      codigo: '35300',
      descripcion: 'SUMINISTRO DE VAPOR Y AGUA CALIENTE',
    ),
    
    // CAPTACIÓN, TRATAMIENTO Y SUMINISTRO DE AGUA
    ActividadEconomica(
      codigo: '36000',
      descripcion: 'CAPTACIÓN, TRATAMIENTO Y SUMINISTRO DE AGUA',
    ),
    
    // EVACUACIÓN DE AGUAS RESIDUALES (ALCANTARILLADO)
    ActividadEconomica(
      codigo: '37000',
      descripcion: 'EVACUACIÓN DE AGUAS RESIDUALES (ALCANTARILLADO)',
    ),
    
    // RECOLECCIÓN, TRATAMIENTO Y ELIMINACIÓN DE DESECHOS; RECICLAJE
    ActividadEconomica(
      codigo: '38110',
      descripcion: 'RECOLECCIÓN Y TRANSPORTE DE DESECHOS SÓLIDOS PROVENIENTE DE HOGARES Y SECTOR URBANO',
    ),
    ActividadEconomica(
      codigo: '38120',
      descripcion: 'RECOLECCIÓN DE DESECHOS PELIGROSOS',
    ),
    ActividadEconomica(
      codigo: '38210',
      descripcion: 'TRATAMIENTO Y ELIMINACIÓN DE DESECHOS INICUOS',
    ),
    ActividadEconomica(
      codigo: '38220',
      descripcion: 'TRATAMIENTO Y ELIMINACIÓN DE DESECHOS PELIGROSOS',
    ),
    ActividadEconomica(
      codigo: '38301',
      descripcion: 'RECICLAJE DE DESPERDICIOS Y DESECHOS TEXTILES',
    ),
    ActividadEconomica(
      codigo: '38302',
      descripcion: 'RECICLAJE DE DESPERDICIOS Y DESECHOS DE PLÁSTICO Y CAUCHO',
    ),
    ActividadEconomica(
      codigo: '38303',
      descripcion: 'RECICLAJE DE DESPERDICIOS Y DESECHOS DE VIDRIO',
    ),
    ActividadEconomica(
      codigo: '38304',
      descripcion: 'RECICLAJE DE DESPERDICIOS Y DESECHOS DE PAPEL Y CARTÓN',
    ),
    ActividadEconomica(
      codigo: '38305',
      descripcion: 'RECICLAJE DE DESPERDICIOS Y DESECHOS METÁLICOS',
    ),
    ActividadEconomica(
      codigo: '38309',
      descripcion: 'RECICLAJE DE DESPERDICIOS Y DESECHOS NO METÁLICOS N.C.P.',
    ),
    
    // ACTIVIDADES DE SANEAMIENTO Y OTROS SERVICIOS DE GESTIÓN DE DESECHOS
    ActividadEconomica(
      codigo: '39000',
      descripcion: 'ACTIVIDADES DE SANEAMIENTO Y OTROS SERVICIOS DE GESTIÓN DE DESECHOS',
    ),
    
    // CONSTRUCCIÓN DE EDIFICIOS
    ActividadEconomica(
      codigo: '41001',
      descripcion: 'CONSTRUCCIÓN DE EDIFICIOS RESIDENCIALES',
    ),
    ActividadEconomica(
      codigo: '41002',
      descripcion: 'CONSTRUCCIÓN DE EDIFICIOS NO RESIDENCIALES',
    ),
    
    // OBRAS DE INGENIERÍA CIVIL
    ActividadEconomica(
      codigo: '42100',
      descripcion: 'CONSTRUCCIÓN DE CARRETERAS, CALLES Y CAMINOS',
    ),
    ActividadEconomica(
      codigo: '42200',
      descripcion: 'CONSTRUCCIÓN DE PROYECTOS DE SERVICIO PÚBLICO',
    ),
    ActividadEconomica(
      codigo: '42900',
      descripcion: 'CONSTRUCCIÓN DE OBRAS DE INGENIERÍA CIVIL N.C.P.',
    ),
    
    // ACTIVIDADES ESPECIALIZADAS DE CONSTRUCCIÓN
    ActividadEconomica(
      codigo: '43110',
      descripcion: 'DEMOLICIÓN',
    ),
    ActividadEconomica(
      codigo: '43120',
      descripcion: 'PREPARACIÓN DE TERRENO',
    ),
    ActividadEconomica(
      codigo: '43210',
      descripcion: 'INSTALACIONES ELÉCTRICAS',
    ),
    ActividadEconomica(
      codigo: '43220',
      descripcion: 'INSTALACIÓN DE FONTANERÍA, CALEFACCIÓN Y AIRE ACONDICIONADO',
    ),
    ActividadEconomica(
      codigo: '43290',
      descripcion: 'OTRAS INSTALACIONES PARA OBRAS DE CONSTRUCCIÓN',
    ),
    ActividadEconomica(
      codigo: '43300',
      descripcion: 'TERMINACIÓN Y ACABADO DE EDIFICIOS',
    ),
    ActividadEconomica(
      codigo: '43900',
      descripcion: 'OTRAS ACTIVIDADES ESPECIALIZADAS DE CONSTRUCCIÓN',
    ),
    ActividadEconomica(
      codigo: '43901',
      descripcion: 'FABRICACIÓN DE TECHOS Y MATERIALES DIVERSOS',
    ),
    
    // COMERCIO AL POR MAYOR Y AL POR MENOR Y REPARACIÓN DE VEHÍCULOS AUTOMOTORES Y MOTOCICLETAS
    ActividadEconomica(
      codigo: '45100',
      descripcion: 'VENTA DE VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '45201',
      descripcion: 'REPARACIÓN MECÁNICA DE VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '45202',
      descripcion: 'REPARACIONES ELÉCTRICAS DEL AUTOMOTOR Y RECARGA DE BATERÍAS',
    ),
    ActividadEconomica(
      codigo: '45203',
      descripcion: 'ENDEREZADO Y PINTURA DE VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '45204',
      descripcion: 'REPARACIONES DE RADIADORES, ESCAPES Y SILENCIADORES',
    ),
    ActividadEconomica(
      codigo: '45205',
      descripcion: 'REPARACIÓN Y RECONSTRUCCIÓN DE VÍAS, STOP Y OTROS ARTÍCULOS DE FIBRA DE VIDRIO',
    ),
    ActividadEconomica(
      codigo: '45206',
      descripcion: 'REPARACIÓN DE LLANTAS DE VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '45207',
      descripcion: 'POLARIZADO DE VEHÍCULOS (MEDIANTE LA ADHESIÓN DE PAPEL ESPECIAL A LOS VIDRIOS)',
    ),
    ActividadEconomica(
      codigo: '45208',
      descripcion: 'LAVADO Y PASTEADO DE VEHÍCULOS (CARWASH)',
    ),
    ActividadEconomica(
      codigo: '45209',
      descripcion: 'REPARACIONES DE VEHÍCULOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '45211',
      descripcion: 'REMOLQUE DE VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '45301',
      descripcion: 'VENTA DE PARTES, PIEZAS Y ACCESORIOS NUEVOS PARA VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '45302',
      descripcion: 'VENTA DE PARTES, PIEZAS Y ACCESORIOS USADOS PARA VEHÍCULOS AUTOMOTORES',
    ),
    ActividadEconomica(
      codigo: '45401',
      descripcion: 'VENTA DE MOTOCICLETAS',
    ),
    ActividadEconomica(
      codigo: '45402',
      descripcion: 'VENTA DE REPUESTOS, PIEZAS Y ACCESORIOS DE MOTOCICLETAS',
    ),
    ActividadEconomica(
      codigo: '45403',
      descripcion: 'MANTENIMIENTO Y REPARACIÓN DE MOTOCICLETAS',
    ),
    
    // COMERCIO AL POR MAYOR, EXCEPTO EL COMERCIO DE VEHÍCULOS AUTOMOTORES Y MOTOCICLETAS
    ActividadEconomica(
      codigo: '46100',
      descripcion: 'VENTA AL POR MAYOR A CAMBIO DE RETRIBUCIÓN O POR CONTRATA',
    ),
    ActividadEconomica(
      codigo: '46201',
      descripcion: 'VENTA AL POR MAYOR DE MATERIAS PRIMAS AGRÍCOLAS',
    ),
    ActividadEconomica(
      codigo: '46202',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS DE LA SILVICULTURA',
    ),
    ActividadEconomica(
      codigo: '46203',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS PECUARIOS Y DE GRANJA',
    ),
    ActividadEconomica(
      codigo: '46211',
      descripcion: 'VENTA DE PRODUCTOS PARA USO AGROPECUARIO',
    ),
    ActividadEconomica(
      codigo: '46291',
      descripcion: 'VENTA AL POR MAYOR DE GRANOS BÁSICOS (CEREALES, LEGUMINOSAS)',
    ),
    ActividadEconomica(
      codigo: '46292',
      descripcion: 'VENTA AL POR MAYOR DE SEMILLAS MEJORADAS PARA CULTIVO',
    ),
    ActividadEconomica(
      codigo: '46293',
      descripcion: 'VENTA AL POR MAYOR DE CAFÉ ORO Y UVA',
    ),
    ActividadEconomica(
      codigo: '46294',
      descripcion: 'VENTA AL POR MAYOR DE CAÑA DE AZÚCAR',
    ),
    ActividadEconomica(
      codigo: '46295',
      descripcion: 'VENTA AL POR MAYOR DE FLORES, PLANTAS Y OTROS PRODUCTOS NATURALES',
    ),
    ActividadEconomica(
      codigo: '46296',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS AGRÍCOLAS',
    ),
    ActividadEconomica(
      codigo: '46297',
      descripcion: 'VENTA AL POR MAYOR DE GANADO BOVINO (VIVO)',
    ),
    ActividadEconomica(
      codigo: '46298',
      descripcion: 'VENTA AL POR MAYOR DE ANIMALES PORCINOS, OVINOS, CAPRINO, CANÍCULAS, APÍCOLAS, AVÍCOLAS VIVOS',
    ),
    ActividadEconomica(
      codigo: '46299',
      descripcion: 'VENTA DE OTRAS ESPECIES VIVAS DEL REINO ANIMAL',
    ),
    ActividadEconomica(
      codigo: '46301',
      descripcion: 'VENTA AL POR MAYOR DE ALIMENTOS',
    ),
    ActividadEconomica(
      codigo: '46302',
      descripcion: 'VENTA AL POR MAYOR DE BEBIDAS',
    ),
    ActividadEconomica(
      codigo: '46303',
      descripcion: 'VENTA AL POR MAYOR DE TABACO',
    ),
    ActividadEconomica(
      codigo: '46371',
      descripcion: 'VENTA AL POR MAYOR DE FRUTAS, HORTALIZAS (VERDURAS), LEGUMBRES Y TUBÉRCULOS',
    ),
    ActividadEconomica(
      codigo: '46372',
      descripcion: 'VENTA AL POR MAYOR DE POLLOS, GALLINAS DESTAZADAS, PAVOS Y OTRAS AVES',
    ),
    ActividadEconomica(
      codigo: '46373',
      descripcion: 'VENTA AL POR MAYOR DE CARNE BOVINA Y PORCINA, PRODUCTOS DE CARNE Y EMBUTIDOS',
    ),
    ActividadEconomica(
      codigo: '46374',
      descripcion: 'VENTA AL POR MAYOR DE HUEVOS',
    ),
    ActividadEconomica(
      codigo: '46375',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS LÁCTEOS',
    ),
    ActividadEconomica(
      codigo: '46376',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS FARINÁCEOS DE PANADERÍA (PAN DULCE, CAKES, RESPOSTERÍA, ETC.)',
    ),
    ActividadEconomica(
      codigo: '46377',
      descripcion: 'VENTA AL POR MAYOR DE PASTAS ALIMENTICIAS, ACEITES Y GRASAS COMESTIBLES VEGETAL Y ANIMAL',
    ),
    ActividadEconomica(
      codigo: '46378',
      descripcion: 'VENTA AL POR MAYOR DE SAL COMESTIBLE',
    ),
    ActividadEconomica(
      codigo: '46379',
      descripcion: 'VENTA AL POR MAYOR DE AZÚCAR',
    ),
    ActividadEconomica(
      codigo: '46391',
      descripcion: 'VENTA AL POR MAYOR DE ABARROTES (VINOS, LICORES, PRODUCTOS ALIMENTICIOS ENVASADOS, ETC.)',
    ),
    ActividadEconomica(
      codigo: '46392',
      descripcion: 'VENTA AL POR MAYOR DE AGUAS GASEOSAS',
    ),
    ActividadEconomica(
      codigo: '46393',
      descripcion: 'VENTA AL POR MAYOR DE AGUA PURIFICADA',
    ),
    ActividadEconomica(
      codigo: '46394',
      descripcion: 'VENTA AL POR MAYOR DE REFRESCOS Y OTRAS BEBIDAS, LÍQUIDAS O EN POLVO',
    ),
    ActividadEconomica(
      codigo: '46395',
      descripcion: 'VENTA AL POR MAYOR DE CERVEZA Y LICORES',
    ),
    ActividadEconomica(
      codigo: '46396',
      descripcion: 'VENTA AL POR MAYOR DE HIELO',
    ),
    ActividadEconomica(
      codigo: '46411',
      descripcion: 'VENTA AL POR MAYOR DE HILADOS, TEJIDOS Y PRODUCTOS TEXTILES DE MERCERÍA',
    ),
    ActividadEconomica(
      codigo: '46412',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS TEXTILES EXCEPTO CONFECCIONES PARA EL HOGAR',
    ),
    ActividadEconomica(
      codigo: '46413',
      descripcion: 'VENTA AL POR MAYOR DE CONFECCIONES TEXTILES PARA EL HOGAR',
    ),
    ActividadEconomica(
      codigo: '46414',
      descripcion: 'VENTA AL POR MAYOR DE PRENDAS DE VESTIR Y ACCESORIOS DE VESTIR',
    ),
    ActividadEconomica(
      codigo: '46415',
      descripcion: 'VENTA AL POR MAYOR DE ROPA USADA',
    ),
    ActividadEconomica(
      codigo: '46416',
      descripcion: 'VENTA AL POR MAYOR DE CALZADO',
    ),
    ActividadEconomica(
      codigo: '46417',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS DE MARROQUINERÍA Y TALABARTERÍA',
    ),
    ActividadEconomica(
      codigo: '46418',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS DE PELETERÍA',
    ),
    ActividadEconomica(
      codigo: '46419',
      descripcion: 'VENTA AL POR MAYOR DE OTROS ARTÍCULOS TEXTILES N.C.P.',
    ),
    ActividadEconomica(
      codigo: '46471',
      descripcion: 'VENTA AL POR MAYOR DE INSTRUMENTOS MUSICALES',
    ),
    ActividadEconomica(
      codigo: '46472',
      descripcion: 'VENTA AL POR MAYOR DE COLCHONES, ALMOHADAS, COJINES, ETC.',
    ),
    ActividadEconomica(
      codigo: '46473',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS DE ALUMINIO PARA EL HOGAR Y PARA OTROS USOS',
    ),
    ActividadEconomica(
      codigo: '46474',
      descripcion: 'VENTA AL POR MAYOR DE DEPÓSITOS Y OTROS ARTÍCULOS PLÁSTICOS PARA EL HOGAR Y OTROS USOS, INCLUYENDO LOS DESECHABLES DE DURAPAX Y NO DESECHABLES',
    ),
    ActividadEconomica(
      codigo: '46475',
      descripcion: 'VENTA AL POR MAYOR DE CÁMARAS FOTOGRÁFICAS, ACCESORIOS Y MATERIALES',
    ),
    ActividadEconomica(
      codigo: '46482',
      descripcion: 'VENTA AL POR MAYOR DE MEDICAMENTOS, ARTÍCULOS Y OTROS PRODUCTOS DE USO VETERINARIO',
    ),
    ActividadEconomica(
      codigo: '46483',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS Y ARTÍCULOS DE BELLEZA Y DE USO PERSONAL',
    ),
    ActividadEconomica(
      codigo: '46484',
      descripcion: 'VENTA DE PRODUCTOS FARMACÉUTICOS Y MEDICINALES',
    ),
    ActividadEconomica(
      codigo: '46491',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS MEDICINALES, COSMÉTICOS, PERFUMERÍA Y PRODUCTOS DE LIMPIEZA',
    ),
    ActividadEconomica(
      codigo: '46492',
      descripcion: 'VENTA AL POR MAYOR DE RELOJES Y ARTÍCULOS DE JOYERÍA',
    ),
    ActividadEconomica(
      codigo: '46493',
      descripcion: 'VENTA AL POR MAYOR DE ELECTRODOMÉSTICOS Y ARTÍCULOS DEL HOGAR EXCEPTO BAZAR; ARTÍCULOS DE ILUMINACIÓN',
    ),
    ActividadEconomica(
      codigo: '46494',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS DE BAZAR Y SIMILARES',
    ),
    ActividadEconomica(
      codigo: '46495',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS DE ÓPTICA',
    ),
    ActividadEconomica(
      codigo: '46496',
      descripcion: 'VENTA AL POR MAYOR DE REVISTAS, PERIÓDICOS, LIBROS, ARTÍCULOS DE LIBRERÍA Y ARTÍCULOS DE PAPEL Y CARTÓN EN GENERAL',
    ),
    ActividadEconomica(
      codigo: '46497',
      descripcion: 'VENTA DE ARTÍCULOS DEPORTIVOS, JUGUETES Y RODADOS',
    ),
    ActividadEconomica(
      codigo: '46498',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS USADOS PARA EL HOGAR O EL USO PERSONAL',
    ),
    ActividadEconomica(
      codigo: '46499',
      descripcion: 'VENTA AL POR MAYOR DE ENSERES DOMÉSTICOS Y DE USO PERSONAL N.C.P.',
    ),
    ActividadEconomica(
      codigo: '46500',
      descripcion: 'VENTA AL POR MAYOR DE BICICLETAS, PARTES, ACCESORIOS Y OTROS',
    ),
    ActividadEconomica(
      codigo: '46510',
      descripcion: 'VENTA AL POR MAYOR DE COMPUTADORAS, EQUIPO PERIFÉRICO Y PROGRAMAS INFORMÁTICOS',
    ),
    ActividadEconomica(
      codigo: '46520',
      descripcion: 'VENTA AL POR MAYOR DE EQUIPOS DE COMUNICACIÓN',
    ),
    ActividadEconomica(
      codigo: '46530',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA Y EQUIPO AGROPECUARIO, ACCESORIOS, PARTES Y SUMINISTROS',
    ),
    ActividadEconomica(
      codigo: '46590',
      descripcion: 'VENTA DE EQUIPOS E INSTRUMENTOS DE USO PROFESIONAL Y CIENTÍFICO Y APARATOS DE MEDIDA Y CONTROL',
    ),
    ActividadEconomica(
      codigo: '46591',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA EQUIPO, ACCESORIOS Y MATERIALES PARA LA INDUSTRIA DE LA MADERA Y SUS PRODUCTOS',
    ),
    ActividadEconomica(
      codigo: '46592',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA, EQUIPO, ACCESORIOS Y MATERIALES PARA LA INDUSTRIA GRÁFICA Y DEL PAPEL, CARTÓN Y PRODUCTOS DE PAPEL Y CARTÓN',
    ),
    ActividadEconomica(
      codigo: '46593',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA, EQUIPO, ACCESORIOS Y MATERIALES PARA LA INDUSTRIA DE PRODUCTOS QUÍMICOS, PLÁSTICO Y CAUCHO',
    ),
    ActividadEconomica(
      codigo: '46594',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA, EQUIPO, ACCESORIOS Y MATERIALES PARA LA INDUSTRIA METÁLICA Y DE SUS PRODUCTOS',
    ),
    ActividadEconomica(
      codigo: '46595',
      descripcion: 'VENTA AL POR MAYOR DE EQUIPAMIENTO PARA USO MÉDICO, ODONTOLÓGICO, VETERINARIO Y SERVICIOS CONEXOS',
    ),
    ActividadEconomica(
      codigo: '46596',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA, EQUIPO, ACCESORIOS Y PARTES PARA LA INDUSTRIA DE LA ALIMENTACIÓN',
    ),
    ActividadEconomica(
      codigo: '46597',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA, EQUIPO, ACCESORIOS Y PARTES PARA LA INDUSTRIA TEXTIL, CONFECCIONES Y CUERO',
    ),
    ActividadEconomica(
      codigo: '46598',
      descripcion: 'VENTA AL POR MAYOR DE MAQUINARIA, EQUIPO Y ACCESORIOS PARA LA CONSTRUCCIÓN Y EXPLOTACIÓN DE MINAS Y CANTERAS',
    ),
    ActividadEconomica(
      codigo: '46599',
      descripcion: 'VENTA AL POR MAYOR DE OTRO TIPO DE MAQUINARIA Y EQUIPO CON SUS ACCESORIOS Y PARTES',
    ),
    ActividadEconomica(
      codigo: '46610',
      descripcion: 'VENTA AL POR MAYOR DE OTROS COMBUSTIBLES SÓLIDOS, LÍQUIDOS, GASEOSOS Y DE PRODUCTOS CONEXOS',
    ),
    ActividadEconomica(
      codigo: '46612',
      descripcion: 'VENTA AL POR MAYOR DE COMBUSTIBLES PARA AUTOMOTORES, AVIONES, BARCOS, MAQUINARIA Y OTROS',
    ),
    ActividadEconomica(
      codigo: '46613',
      descripcion: 'VENTA AL POR MAYOR DE LUBRICANTES, GRASAS Y OTROS ACEITES PARA AUTOMOTORES, MAQUINARIA INDUSTRIAL, ETC.',
    ),
    ActividadEconomica(
      codigo: '46614',
      descripcion: 'VENTA AL POR MAYOR DE GAS PROPANO',
    ),
    ActividadEconomica(
      codigo: '46615',
      descripcion: 'VENTA AL POR MAYOR DE LEÑA Y CARBÓN',
    ),
    ActividadEconomica(
      codigo: '46620',
      descripcion: 'VENTA AL POR MAYOR DE METALES Y MINERALES METALÍFEROS',
    ),
    ActividadEconomica(
      codigo: '46631',
      descripcion: 'VENTA AL POR MAYOR DE PUERTAS, VENTANAS, VITRINAS Y SIMILARES',
    ),
    ActividadEconomica(
      codigo: '46632',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS DE FERRETERÍA Y PINTURERÍAS',
    ),
    ActividadEconomica(
      codigo: '46633',
      descripcion: 'VIDRIERÍAS',
    ),
    ActividadEconomica(
      codigo: '46634',
      descripcion: 'VENTA AL POR MAYOR DE MADERAS',
    ),
    ActividadEconomica(
      codigo: '46639',
      descripcion: 'VENTA AL POR MAYOR DE MATERIALES PARA LA CONSTRUCCIÓN N.C.P.',
    ),
    ActividadEconomica(
      codigo: '46691',
      descripcion: 'VENTA AL POR MAYOR DE SAL INDUSTRIAL SIN YODAR',
    ),
    ActividadEconomica(
      codigo: '46692',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS INTERMEDIOS Y DESECHOS DE ORIGEN TEXTIL',
    ),
    ActividadEconomica(
      codigo: '46693',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS INTERMEDIOS Y DESECHOS DE ORIGEN METÁLICO',
    ),
    ActividadEconomica(
      codigo: '46694',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS INTERMEDIOS Y DESECHOS DE PAPEL Y CARTÓN',
    ),
    ActividadEconomica(
      codigo: '46695',
      descripcion: 'VENTA AL POR MAYOR FERTILIZANTES, ABONOS, AGROQUÍMICOS Y PRODUCTOS SIMILARES',
    ),
    ActividadEconomica(
      codigo: '46696',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS INTERMEDIOS Y DESECHOS DE ORIGEN PLÁSTICO',
    ),
    ActividadEconomica(
      codigo: '46697',
      descripcion: 'VENTA AL POR MAYOR DE TINTAS PARA IMPRENTA, PRODUCTOS CURTIENTES Y MATERIAS Y PRODUCTOS COLORANTES',
    ),
    ActividadEconomica(
      codigo: '46698',
      descripcion: 'VENTA DE PRODUCTOS INTERMEDIOS Y DESECHOS DE ORIGEN QUÍMICO Y DE CAUCHO',
    ),
    ActividadEconomica(
      codigo: '46699',
      descripcion: 'VENTA AL POR MAYOR DE PRODUCTOS INTERMEDIOS Y DESECHOS NCP',
    ),
    ActividadEconomica(
      codigo: '46701',
      descripcion: 'VENTA DE ALGODÓN EN ORO',
    ),
    ActividadEconomica(
      codigo: '46900',
      descripcion: 'VENTA AL POR MAYOR DE OTROS PRODUCTOS',
    ),
    ActividadEconomica(
      codigo: '46901',
      descripcion: 'VENTA AL POR MAYOR DE COHETES Y OTROS PRODUCTOS PIROTÉCNICOS',
    ),
    ActividadEconomica(
      codigo: '46902',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS DIVERSOS PARA CONSUMO HUMANO',
    ),
    ActividadEconomica(
      codigo: '46903',
      descripcion: 'VENTA AL POR MAYOR DE ARMAS DE FUEGO, MUNICIONES Y ACCESORIOS',
    ),
    ActividadEconomica(
      codigo: '46904',
      descripcion: 'VENTA AL POR MAYOR DE TOLDOS Y TIENDAS DE CAMPAÑA DE CUALQUIER MATERIAL',
    ),
    ActividadEconomica(
      codigo: '46905',
      descripcion: 'VENTA AL POR MAYOR DE EXHIBIDORES PUBLICITARIOS Y RÓTULOS',
    ),
    ActividadEconomica(
      codigo: '46906',
      descripcion: 'VENTA AL POR MAYOR DE ARTÍCULOS PROMOCIONALES DIVERSOS',
    ),
    
    // COMERCIO AL POR MENOR, EXCEPTO DE VEHÍCULOS AUTOMOTORES Y MOTOCICLETAS
    ActividadEconomica(
      codigo: '47111',
      descripcion: 'VENTA EN SUPERMERCADOS',
    ),
    ActividadEconomica(
      codigo: '47112',
      descripcion: 'VENTA EN TIENDAS DE ARTÍCULOS DE PRIMERA NECESIDAD',
    ),
    ActividadEconomica(
      codigo: '47119',
      descripcion: 'ALMACENES (VENTA DE DIVERSOS ARTÍCULOS)',
    ),
    ActividadEconomica(
      codigo: '47120',
      descripcion: 'ALMACENES (VENTA DE DIVERSOS ARTÍCULOS), Y VENTA DE VEHÍCULOS AUTOMOTORES Y MOTOCICLETAS',
    ),
    ActividadEconomica(
      codigo: '47190',
      descripcion: 'VENTA AL POR MENOR DE OTROS PRODUCTOS EN COMERCIOS NO ESPECIALIZADOS',
    ),
    ActividadEconomica(
      codigo: '47199',
      descripcion: 'VENTA DE ESTABLECIMIENTOS NO ESPECIALIZADOS CON SURTIDO COMPUESTO PRINCIPALMENTE DE ALIMENTOS, BEBIDAS Y TABACO',
    ),
    ActividadEconomica(
      codigo: '47211',
      descripcion: 'VENTA AL POR MENOR DE FRUTAS Y HORTALIZAS',
    ),
    ActividadEconomica(
      codigo: '47212',
      descripcion: 'VENTA AL POR MENOR DE CARNES, EMBUTIDOS Y PRODUCTOS DE GRANJA',
    ),
    ActividadEconomica(
      codigo: '47213',
      descripcion: 'VENTA AL POR MENOR DE PESCADO Y MARISCOS',
    ),
    ActividadEconomica(
      codigo: '47214',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS LÁCTEOS',
    ),
    ActividadEconomica(
      codigo: '47215',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS DE PANADERÍA, REPOSTERÍA Y GALLETAS',
    ),
    ActividadEconomica(
      codigo: '47216',
      descripcion: 'VENTA AL POR MENOR DE HUEVOS',
    ),
    ActividadEconomica(
      codigo: '47217',
      descripcion: 'VENTA AL POR MENOR DE CARNES Y PRODUCTOS CÁRNICOS',
    ),
    ActividadEconomica(
      codigo: '47218',
      descripcion: 'VENTA AL POR MENOR DE GRANOS BÁSICOS Y OTROS',
    ),
    ActividadEconomica(
      codigo: '47219',
      descripcion: 'VENTA AL POR MENOR DE ALIMENTOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '47221',
      descripcion: 'VENTA AL POR MENOR DE HIELO',
    ),
    ActividadEconomica(
      codigo: '47223',
      descripcion: 'VENTA DE BEBIDAS NO ALCOHÓLICAS, PARA SU CONSUMO FUERA DEL ESTABLECIMIENTO',
    ),
    ActividadEconomica(
      codigo: '47224',
      descripcion: 'VENTA DE BEBIDAS ALCOHÓLICAS, PARA SU CONSUMO FUERA DEL ESTABLECIMIENTO',
    ),
    ActividadEconomica(
      codigo: '47225',
      descripcion: 'VENTA DE BEBIDAS ALCOHÓLICAS PARA SU CONSUMO DENTRO DEL ESTABLECIMIENTO',
    ),
    ActividadEconomica(
      codigo: '47230',
      descripcion: 'VENTA AL POR MENOR DE TABACO',
    ),
    ActividadEconomica(
      codigo: '47300',
      descripcion: 'VENTA DE COMBUSTIBLES, LUBRICANTES Y OTROS (GASOLINERAS)',
    ),
    ActividadEconomica(
      codigo: '47411',
      descripcion: 'VENTA AL POR MENOR DE COMPUTADORAS Y EQUIPO PERIFÉRICO',
    ),
    ActividadEconomica(
      codigo: '47412',
      descripcion: 'VENTA DE EQUIPO Y ACCESORIOS DE TELECOMUNICACIÓN',
    ),
    ActividadEconomica(
      codigo: '47420',
      descripcion: 'VENTA AL POR MENOR DE EQUIPO DE AUDIO Y VIDEO',
    ),
    ActividadEconomica(
      codigo: '47510',
      descripcion: 'VENTA AL POR MENOR DE HILADOS, TEJIDOS Y PRODUCTOS TEXTILES DE MERCERÍA; CONFECCIONES PARA EL HOGAR Y TEXTILES N.C.P.',
    ),
    ActividadEconomica(
      codigo: '47521',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS DE MADERA',
    ),
    ActividadEconomica(
      codigo: '47522',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DE FERRETERÍA',
    ),
    ActividadEconomica(
      codigo: '47523',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS DE PINTURERÍAS',
    ),
    ActividadEconomica(
      codigo: '47524',
      descripcion: 'VENTA AL POR MENOR EN VIDRIERÍAS',
    ),
    ActividadEconomica(
      codigo: '47529',
      descripcion: 'VENTA AL POR MENOR DE MATERIALES DE CONSTRUCCIÓN Y ARTÍCULOS CONEXOS',
    ),
    ActividadEconomica(
      codigo: '47530',
      descripcion: 'VENTA AL POR MENOR DE TAPICES, ALFOMBRAS Y REVESTIMIENTOS DE PAREDES Y PISOS EN COMERCIOS ESPECIALIZADOS',
    ),
    ActividadEconomica(
      codigo: '47591',
      descripcion: 'VENTA AL POR MENOR DE MUEBLES',
    ),
    ActividadEconomica(
      codigo: '47592',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DE BAZAR',
    ),
    ActividadEconomica(
      codigo: '47593',
      descripcion: 'VENTA AL POR MENOR DE APARATOS ELECTRODOMÉSTICOS, REPUESTOS Y ACCESORIOS',
    ),
    ActividadEconomica(
      codigo: '47594',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS ELÉCTRICOS Y DE ILUMINACIÓN',
    ),
    ActividadEconomica(
      codigo: '47598',
      descripcion: 'VENTA AL POR MENOR DE INSTRUMENTOS MUSICALES',
    ),
    ActividadEconomica(
      codigo: '47610',
      descripcion: 'VENTA AL POR MENOR DE LIBROS, PERIÓDICOS Y ARTÍCULOS DE PAPELERÍA EN COMERCIOS ESPECIALIZADOS',
    ),
    ActividadEconomica(
      codigo: '47620',
      descripcion: 'VENTA AL POR MENOR DE DISCOS LÁSER, CASSETTES, CINTAS DE VIDEO Y OTROS',
    ),
    ActividadEconomica(
      codigo: '47630',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS Y EQUIPOS DE DEPORTE',
    ),
    ActividadEconomica(
      codigo: '47631',
      descripcion: 'VENTA AL POR MENOR DE BICICLETAS, ACCESORIOS Y REPUESTOS',
    ),
    ActividadEconomica(
      codigo: '47640',
      descripcion: 'VENTA AL POR MENOR DE JUEGOS Y JUGUETES EN COMERCIOS ESPECIALIZADOS',
    ),
    ActividadEconomica(
      codigo: '47711',
      descripcion: 'VENTA AL POR MENOR DE PRENDAS DE VESTIR Y ACCESORIOS DE VESTIR',
    ),
    ActividadEconomica(
      codigo: '47712',
      descripcion: 'VENTA AL POR MENOR DE CALZADO',
    ),
    ActividadEconomica(
      codigo: '47713',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DE PELETERÍA, MARROQUINERÍA Y TALABARTERÍA',
    ),
    ActividadEconomica(
      codigo: '47721',
      descripcion: 'VENTA AL POR MENOR DE MEDICAMENTOS FARMACÉUTICOS Y OTROS MATERIALES Y ARTÍCULOS DE USO MÉDICO, ODONTOLÓGICO Y VETERINARIO',
    ),
    ActividadEconomica(
      codigo: '47722',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS COSMÉTICOS Y DE TOCADOR',
    ),
    ActividadEconomica(
      codigo: '47731',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS DE JOYERÍA, BISUTERÍA, ÓPTICA, RELOJERÍA',
    ),
    ActividadEconomica(
      codigo: '47732',
      descripcion: 'VENTA AL POR MENOR DE PLANTAS, SEMILLAS, ANIMALES Y ARTÍCULOS CONEXOS',
    ),
    ActividadEconomica(
      codigo: '47733',
      descripcion: 'VENTA AL POR MENOR DE COMBUSTIBLES DE USO DOMÉSTICO (GAS PROPANO Y GAS LICUADO)',
    ),
    ActividadEconomica(
      codigo: '47734',
      descripcion: 'VENTA AL POR MENOR DE ARTESANÍAS, ARTÍCULOS CERÁMICOS Y RECUERDOS EN GENERAL',
    ),
    ActividadEconomica(
      codigo: '47735',
      descripcion: 'VENTA AL POR MENOR DE ATAÚDES, LÁPIDAS Y CRUCES, TROFEOS, ARTÍCULOS RELIGIOSOS EN GENERAL',
    ),
    ActividadEconomica(
      codigo: '47736',
      descripcion: 'VENTA AL POR MENOR DE ARMAS DE FUEGO, MUNICIONES Y ACCESORIOS',
    ),
    ActividadEconomica(
      codigo: '47737',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DE COHETERÍA Y PIROTÉCNICOS',
    ),
    ActividadEconomica(
      codigo: '47738',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DESECHABLES DE USO PERSONAL Y DOMÉSTICO (SERVILLETAS, PAPEL HIGIÉNICO, PAÑALES, TOALLAS SANITARIAS, ETC.)',
    ),
    ActividadEconomica(
      codigo: '47739',
      descripcion: 'VENTA AL POR MENOR DE OTROS PRODUCTOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '47741',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS USADOS',
    ),
    ActividadEconomica(
      codigo: '47742',
      descripcion: 'VENTA AL POR MENOR DE TEXTILES Y CONFECCIONES USADOS',
    ),
    ActividadEconomica(
      codigo: '47743',
      descripcion: 'VENTA AL POR MENOR DE LIBROS, REVISTAS, PAPEL Y CARTÓN USADOS',
    ),
    ActividadEconomica(
      codigo: '47749',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS USADOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '47811',
      descripcion: 'VENTA AL POR MENOR DE FRUTAS, VERDURAS Y HORTALIZAS',
    ),
    ActividadEconomica(
      codigo: '47814',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS LÁCTEOS',
    ),
    ActividadEconomica(
      codigo: '47815',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS DE PANADERÍA, GALLETAS Y SIMILARES',
    ),
    ActividadEconomica(
      codigo: '47816',
      descripcion: 'VENTA AL POR MENOR DE BEBIDAS',
    ),
    ActividadEconomica(
      codigo: '47818',
      descripcion: 'VENTA AL POR MENOR EN TIENDAS DE MERCADO Y PUESTOS',
    ),
    ActividadEconomica(
      codigo: '47821',
      descripcion: 'VENTA AL POR MENOR DE HILADOS, TEJIDOS Y PRODUCTOS TEXTILES DE MERCERÍA EN PUESTOS DE MERCADOS Y FERIAS',
    ),
    ActividadEconomica(
      codigo: '47822',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS TEXTILES EXCEPTO CONFECCIONES PARA EL HOGAR EN PUESTOS DE MERCADOS Y FERIAS',
    ),
    ActividadEconomica(
      codigo: '47823',
      descripcion: 'VENTA AL POR MENOR DE CONFECCIONES TEXTILES PARA EL HOGAR EN PUESTOS DE MERCADOS Y FERIAS',
    ),
    ActividadEconomica(
      codigo: '47824',
      descripcion: 'VENTA AL POR MENOR DE PRENDAS DE VESTIR, ACCESORIOS DE VESTIR Y SIMILARES EN PUESTOS DE MERCADOS Y FERIAS',
    ),
    ActividadEconomica(
      codigo: '47825',
      descripcion: 'VENTA AL POR MENOR DE ROPA USADA',
    ),
    ActividadEconomica(
      codigo: '47826',
      descripcion: 'VENTA AL POR MENOR DE CALZADO, ARTÍCULOS DE MARROQUINERÍA Y TALABARTERÍA EN PUESTOS DE MERCADOS Y FERIAS',
    ),
    ActividadEconomica(
      codigo: '47827',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DE MARROQUINERÍA Y TALABARTERÍA EN PUESTOS DE MERCADOS Y FERIAS',
    ),
    ActividadEconomica(
      codigo: '47829',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS TEXTILES NCP EN PUESTOS DE MERCADOS Y FERIAS',
    ),
    ActividadEconomica(
      codigo: '47891',
      descripcion: 'VENTA AL POR MENOR DE ANIMALES, FLORES Y PRODUCTOS CONEXOS EN PUESTOS DE FERIA Y MERCADOS',
    ),
    ActividadEconomica(
      codigo: '47892',
      descripcion: 'VENTA AL POR MENOR DE PRODUCTOS MEDICINALES, COSMÉTICOS, DE TOCADOR Y DE LIMPIEZA EN PUESTOS DE FERIAS Y MERCADOS',
    ),
    ActividadEconomica(
      codigo: '47893',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DE BAZAR EN PUESTOS DE FERIAS Y MERCADOS',
    ),
    ActividadEconomica(
      codigo: '47894',
      descripcion: 'VENTA AL POR MENOR DE ARTÍCULOS DE PAPEL, ENVASES, LIBROS, REVISTAS Y CONEXOS EN PUESTOS DE FERIA Y MERCADOS',
    ),
    ActividadEconomica(
      codigo: '47895',
      descripcion: 'VENTA AL POR MENOR DE MATERIALES DE CONSTRUCCIÓN, ELECTRODOMÉSTICOS, ACCESORIOS PARA AUTOS Y SIMILARES EN PUESTOS DE FERIA Y MERCADOS',
    ),
    ActividadEconomica(
      codigo: '47896',
      descripcion: 'VENTA AL POR MENOR DE EQUIPOS ACCESORIOS PARA LAS COMUNICACIONES EN PUESTOS DE FERIA Y MERCADOS',
    ),
    ActividadEconomica(
      codigo: '47899',
      descripcion: 'VENTA AL POR MENOR EN PUESTOS DE FERIAS Y MERCADOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '47910',
      descripcion: 'VENTA AL POR MENOR POR CORREO O INTERNET',
    ),
    ActividadEconomica(
      codigo: '47990',
      descripcion: 'OTROS TIPOS DE VENTA AL POR MENOR NO REALIZADA, EN ALMACENES, PUESTOS DE VENTA O MERCADO',
    ),
    
    // TRANSPORTE POR VÍA TERRESTRE Y TRANSPORTE POR TUBERÍAS
    ActividadEconomica(
      codigo: '49110',
      descripcion: 'TRANSPORTE INTERURBANO DE PASAJEROS POR FERROCARRIL',
    ),
    ActividadEconomica(
      codigo: '49120',
      descripcion: 'TRANSPORTE DE CARGA POR FERROCARRIL',
    ),
    ActividadEconomica(
      codigo: '49211',
      descripcion: 'TRANSPORTE DE PASAJEROS URBANOS E INTERURBANO MEDIANTE BUSES',
    ),
    ActividadEconomica(
      codigo: '49212',
      descripcion: 'TRANSPORTE DE PASAJEROS INTERDEPARTAMENTAL MEDIANTE MICROBUSES',
    ),
    ActividadEconomica(
      codigo: '49213',
      descripcion: 'TRANSPORTE DE PASAJEROS URBANOS E INTERURBANO MEDIANTE MICROBUSES',
    ),
    ActividadEconomica(
      codigo: '49214',
      descripcion: 'TRANSPORTE DE PASAJEROS INTERDEPARTAMENTAL MEDIANTE BUSES',
    ),
    ActividadEconomica(
      codigo: '49221',
      descripcion: 'TRANSPORTE INTERNACIONAL DE PASAJEROS',
    ),
    ActividadEconomica(
      codigo: '49222',
      descripcion: 'TRANSPORTE DE PASAJEROS MEDIANTE TAXIS Y AUTOS CON CHOFER',
    ),
    ActividadEconomica(
      codigo: '49223',
      descripcion: 'TRANSPORTE ESCOLAR',
    ),
    ActividadEconomica(
      codigo: '49225',
      descripcion: 'TRANSPORTE DE PASAJEROS PARA EXCURSIONES',
    ),
    ActividadEconomica(
      codigo: '49226',
      descripcion: 'SERVICIOS DE TRANSPORTE DE PERSONAL',
    ),
    ActividadEconomica(
      codigo: '49229',
      descripcion: 'TRANSPORTE DE PASAJEROS POR VÍA TERRESTRE NCP',
    ),
    ActividadEconomica(
      codigo: '49231',
      descripcion: 'TRANSPORTE DE CARGA URBANO',
    ),
    ActividadEconomica(
      codigo: '49232',
      descripcion: 'TRANSPORTE NACIONAL DE CARGA',
    ),
    ActividadEconomica(
      codigo: '49233',
      descripcion: 'TRANSPORTE DE CARGA INTERNACIONAL',
    ),
    ActividadEconomica(
      codigo: '49234',
      descripcion: 'SERVICIOS DE MUDANZA',
    ),
    ActividadEconomica(
      codigo: '49235',
      descripcion: 'ALQUILER DE VEHÍCULOS DE CARGA CON CONDUCTOR',
    ),
    ActividadEconomica(
      codigo: '49300',
      descripcion: 'TRANSPORTE POR OLEODUCTO O GASODUCTO',
    ),
    
    // TRANSPORTE POR VÍA ACUÁTICA
    ActividadEconomica(
      codigo: '50110',
      descripcion: 'TRANSPORTE DE PASAJEROS MARÍTIMO Y DE CABOTAJE',
    ),
    ActividadEconomica(
      codigo: '50120',
      descripcion: 'TRANSPORTE DE CARGA MARÍTIMO Y DE CABOTAJE',
    ),
    ActividadEconomica(
      codigo: '50211',
      descripcion: 'TRANSPORTE DE PASAJEROS POR VÍAS DE NAVEGACIÓN INTERIORES',
    ),
    ActividadEconomica(
      codigo: '50212',
      descripcion: 'ALQUILER DE EQUIPO DE TRANSPORTE DE PASAJEROS POR VÍAS DE NAVEGACIÓN INTERIOR CON CONDUCTOR',
    ),
    ActividadEconomica(
      codigo: '50220',
      descripcion: 'TRANSPORTE DE CARGA POR VÍAS DE NAVEGACIÓN INTERIORES',
    ),
    
    // TRANSPORTE POR VÍA AÉREA
    ActividadEconomica(
      codigo: '51100',
      descripcion: 'TRANSPORTE AÉREO DE PASAJEROS',
    ),
    ActividadEconomica(
      codigo: '51201',
      descripcion: 'TRANSPORTE DE CARGA POR VÍA AÉREA',
    ),
    ActividadEconomica(
      codigo: '51202',
      descripcion: 'ALQUILER DE EQUIPO DE AEROTRANSPORTE CON OPERADORES PARA EL PROPÓSITO DE TRANSPORTAR CARGA',
    ),
    
    // ALMACENAMIENTO Y ACTIVIDADES DE APOYO AL TRANSPORTE
    ActividadEconomica(
      codigo: '52101',
      descripcion: 'ALQUILER DE INSTALACIONES DE ALMACENAMIENTO EN ZONAS FRANCAS',
    ),
    ActividadEconomica(
      codigo: '52102',
      descripcion: 'ALQUILER DE SILOS PARA CONSERVACIÓN Y ALMACENAMIENTO DE GRANOS',
    ),
    ActividadEconomica(
      codigo: '52103',
      descripcion: 'ALQUILER DE INSTALACIONES CON REFRIGERACIÓN PARA ALMACENAMIENTO Y CONSERVACIÓN DE ALIMENTOS Y OTROS PRODUCTOS',
    ),
    ActividadEconomica(
      codigo: '52109',
      descripcion: 'ALQUILER DE BODEGAS PARA ALMACENAMIENTO Y DEPÓSITO N.C.P.',
    ),
    ActividadEconomica(
      codigo: '52211',
      descripcion: 'SERVICIO DE GARAJE Y ESTACIONAMIENTO',
    ),
    ActividadEconomica(
      codigo: '52212',
      descripcion: 'SERVICIOS DE TERMINALES PARA EL TRANSPORTE POR VÍA TERRESTRE',
    ),
    ActividadEconomica(
      codigo: '52219',
      descripcion: 'SERVICIOS PARA EL TRANSPORTE POR VÍA TERRESTRE N.C.P.',
    ),
    ActividadEconomica(
      codigo: '52220',
      descripcion: 'SERVICIOS PARA EL TRANSPORTE ACUÁTICO',
    ),
    ActividadEconomica(
      codigo: '52230',
      descripcion: 'SERVICIOS PARA EL TRANSPORTE AÉREO',
    ),
    ActividadEconomica(
      codigo: '52240',
      descripcion: 'MANIPULACIÓN DE CARGA',
    ),
    ActividadEconomica(
      codigo: '52290',
      descripcion: 'SERVICIOS PARA EL TRANSPORTE NCP',
    ),
    ActividadEconomica(
      codigo: '52291',
      descripcion: 'AGENCIAS DE TRAMITACIONES ADUANALES',
    ),
    
    // ACTIVIDADES POSTALES Y DE MENSAJERÍA
    ActividadEconomica(
      codigo: '53100',
      descripcion: 'SERVICIOS DE CORREO NACIONAL',
    ),
    ActividadEconomica(
      codigo: '53200',
      descripcion: 'ACTIVIDADES DE CORREO DISTINTAS A LAS ACTIVIDADES POSTALES NACIONALES',
    ),
    ActividadEconomica(
      codigo: '53201',
      descripcion: 'AGENCIA PRIVADA DE CORREO Y ENCOMIENDAS',
    ),
    
    // ACTIVIDADES DE ALOJAMIENTO
    ActividadEconomica(
      codigo: '55101',
      descripcion: 'ACTIVIDADES DE ALOJAMIENTO PARA ESTANCIAS CORTAS',
    ),
    ActividadEconomica(
      codigo: '55102',
      descripcion: 'HOTELES',
    ),
    ActividadEconomica(
      codigo: '55200',
      descripcion: 'ACTIVIDADES DE CAMPAMENTOS, PARQUES DE VEHÍCULOS DE RECREO Y PARQUES DE CARAVANAS',
    ),
    ActividadEconomica(
      codigo: '55900',
      descripcion: 'ALOJAMIENTO N.C.P.',
    ),
    
    // ACTIVIDADES DE SERVICIO DE COMIDAS Y BEBIDAS
    ActividadEconomica(
      codigo: '56101',
      descripcion: 'RESTAURANTES',
    ),
    ActividadEconomica(
      codigo: '56106',
      descripcion: 'PUPUSERÍA',
    ),
    ActividadEconomica(
      codigo: '56107',
      descripcion: 'ACTIVIDADES VARIAS DE RESTAURANTES',
    ),
    ActividadEconomica(
      codigo: '56108',
      descripcion: 'COMEDORES',
    ),
    ActividadEconomica(
      codigo: '56109',
      descripcion: 'MERENDEROS AMBULANTES',
    ),
    ActividadEconomica(
      codigo: '56210',
      descripcion: 'PREPARACIÓN DE COMIDA PARA EVENTOS ESPECIALES',
    ),
    ActividadEconomica(
      codigo: '56291',
      descripcion: 'SERVICIOS DE PROVISIÓN DE COMIDAS POR CONTRATO',
    ),
    ActividadEconomica(
      codigo: '56292',
      descripcion: 'SERVICIOS DE CONCESIÓN DE CAFETINES Y CHALET EN EMPRESAS E INSTITUCIONES',
    ),
    ActividadEconomica(
      codigo: '56299',
      descripcion: 'SERVICIOS DE PREPARACIÓN DE COMIDAS NCP',
    ),
    ActividadEconomica(
      codigo: '56301',
      descripcion: 'SERVICIO DE EXPENDIO DE BEBIDAS EN SALONES Y BARES',
    ),
    ActividadEconomica(
      codigo: '56302',
      descripcion: 'SERVICIO DE EXPENDIO DE BEBIDAS EN PUESTOS CALLEJEROS, MERCADOS Y FERIAS',
    ),
    
    // ACTIVIDADES DE EDICIÓN
    ActividadEconomica(
      codigo: '58110',
      descripcion: 'EDICIÓN DE LIBROS, FOLLETOS, PARTITURAS Y OTRAS EDICIONES DISTINTAS A ESTAS',
    ),
    ActividadEconomica(
      codigo: '58120',
      descripcion: 'EDICIÓN DE DIRECTORIOS Y LISTAS DE CORREOS',
    ),
    ActividadEconomica(
      codigo: '58130',
      descripcion: 'EDICIÓN DE PERIÓDICOS, REVISTAS Y OTRAS PUBLICACIONES PERIÓDICAS',
    ),
    ActividadEconomica(
      codigo: '58190',
      descripcion: 'OTRAS ACTIVIDADES DE EDICIÓN',
    ),
    ActividadEconomica(
      codigo: '58200',
      descripcion: 'EDICIÓN DE PROGRAMAS INFORMÁTICOS (SOFTWARE)',
    ),
    
    // ACTIVIDADES DE PRODUCCIÓN DE PELÍCULAS CINEMATOGRÁFICAS, VIDEOS Y PROGRAMAS DE TELEVISIÓN, GRABACIÓN DE SONIDO Y EDICIÓN DE MÚSICA
    ActividadEconomica(
      codigo: '59110',
      descripcion: 'ACTIVIDADES DE PRODUCCIÓN CINEMATOGRÁFICA',
    ),
    ActividadEconomica(
      codigo: '59120',
      descripcion: 'ACTIVIDADES DE POST PRODUCCIÓN DE PELÍCULAS, VIDEOS Y PROGRAMAS DE TELEVISIÓN',
    ),
    ActividadEconomica(
      codigo: '59130',
      descripcion: 'ACTIVIDADES DE DISTRIBUCIÓN DE PELÍCULAS CINEMATOGRÁFICAS, VIDEOS Y PROGRAMAS DE TELEVISIÓN',
    ),
    ActividadEconomica(
      codigo: '59140',
      descripcion: 'ACTIVIDADES DE EXHIBICIÓN DE PELÍCULAS CINEMATOGRÁFICAS Y CINTAS DE VÍDEO',
    ),
    ActividadEconomica(
      codigo: '59200',
      descripcion: 'ACTIVIDADES DE EDICIÓN Y GRABACIÓN DE MÚSICA',
    ),
    
    // ACTIVIDADES DE PROGRAMACIÓN Y TRANSMISIÓN
    ActividadEconomica(
      codigo: '60100',
      descripcion: 'SERVICIOS DE DIFUSIONES DE RADIO',
    ),
    ActividadEconomica(
      codigo: '60201',
      descripcion: 'ACTIVIDADES DE PROGRAMACIÓN Y DIFUSIÓN DE TELEVISIÓN ABIERTA',
    ),
    ActividadEconomica(
      codigo: '60202',
      descripcion: 'ACTIVIDADES DE SUSCRIPCIÓN Y DIFUSIÓN DE TELEVISIÓN POR CABLE Y/O SUSCRIPCIÓN',
    ),
    ActividadEconomica(
      codigo: '60299',
      descripcion: 'SERVICIOS DE TELEVISIÓN, INCLUYE TELEVISIÓN POR CABLE',
    ),
    ActividadEconomica(
      codigo: '60900',
      descripcion: 'PROGRAMACIÓN Y TRANSMISIÓN DE RADIO Y TELEVISIÓN',
    ),
    
    // TELECOMUNICACIONES
    ActividadEconomica(
      codigo: '61101',
      descripcion: 'SERVICIO DE TELEFONÍA',
    ),
    ActividadEconomica(
      codigo: '61102',
      descripcion: 'SERVICIO DE INTERNET',
    ),
    ActividadEconomica(
      codigo: '61103',
      descripcion: 'SERVICIO DE TELEFONÍA FIJA',
    ),
    ActividadEconomica(
      codigo: '61109',
      descripcion: 'SERVICIO DE INTERNET N.C.P.',
    ),
    ActividadEconomica(
      codigo: '61201',
      descripcion: 'SERVICIOS DE TELEFONÍA CELULAR',
    ),
    ActividadEconomica(
      codigo: '61202',
      descripcion: 'SERVICIOS DE INTERNET INALÁMBRICO',
    ),
    ActividadEconomica(
      codigo: '61209',
      descripcion: 'SERVICIOS DE TELECOMUNICACIONES INALÁMBRICO N.C.P.',
    ),
    ActividadEconomica(
      codigo: '61301',
      descripcion: 'TELECOMUNICACIONES SATELITALES',
    ),
    ActividadEconomica(
      codigo: '61309',
      descripcion: 'COMUNICACIÓN VÍA SATÉLITE N.C.P.',
    ),
    ActividadEconomica(
      codigo: '61900',
      descripcion: 'ACTIVIDADES DE TELECOMUNICACIÓN N.C.P.',
    ),
    
    // PROGRAMACIÓN INFORMÁTICA, CONSULTORÍA INFORMÁTICA Y ACTIVIDADES CONEXAS
    ActividadEconomica(
      codigo: '62010',
      descripcion: 'PROGRAMACIÓN INFORMÁTICA',
    ),
    ActividadEconomica(
      codigo: '62020',
      descripcion: 'CONSULTORÍAS Y GESTIÓN DE SERVICIOS INFORMÁTICOS',
    ),
    ActividadEconomica(
      codigo: '62090',
      descripcion: 'OTRAS ACTIVIDADES DE TECNOLOGÍA DE INFORMACIÓN Y SERVICIOS DE COMPUTADORA',
    ),
    
    // ACTIVIDADES DE SERVICIOS DE INFORMACIÓN
    ActividadEconomica(
      codigo: '63110',
      descripcion: 'PROCESAMIENTO DE DATOS Y ACTIVIDADES RELACIONADAS',
    ),
    ActividadEconomica(
      codigo: '63120',
      descripcion: 'PORTALES WEB',
    ),
    ActividadEconomica(
      codigo: '63910',
      descripcion: 'SERVICIOS DE AGENCIAS DE NOTICIAS',
    ),
    ActividadEconomica(
      codigo: '63990',
      descripcion: 'OTROS SERVICIOS DE INFORMACIÓN N.C.P.',
    ),
    
    // ACTIVIDADES DE SERVICIOS FINANCIEROS EXCEPTO LAS DE SEGUROS Y FONDOS DE PENSIONES
    ActividadEconomica(
      codigo: '64110',
      descripcion: 'SERVICIOS PROVISTOS POR EL BANCO CENTRAL DE EL SALVADOR',
    ),
    ActividadEconomica(
      codigo: '64190',
      descripcion: 'BANCOS',
    ),
    ActividadEconomica(
      codigo: '64192',
      descripcion: 'ENTIDADES DEDICADAS AL ENVÍO DE REMESAS',
    ),
    ActividadEconomica(
      codigo: '64199',
      descripcion: 'OTRAS ENTIDADES FINANCIERAS',
    ),
    ActividadEconomica(
      codigo: '64200',
      descripcion: 'ACTIVIDADES DE SOCIEDADES DE CARTERA',
    ),
    ActividadEconomica(
      codigo: '64300',
      descripcion: 'FIDEICOMISOS, FONDOS Y OTRAS FUENTES DE FINANCIAMIENTO',
    ),
    ActividadEconomica(
      codigo: '64910',
      descripcion: 'ARRENDAMIENTOS FINANCIEROS',
    ),
    ActividadEconomica(
      codigo: '64920',
      descripcion: 'ASOCIACIONES COOPERATIVAS DE AHORRO Y CRÉDITO DEDICADAS A LA INTERMEDIACIÓN FINANCIERA',
    ),
    ActividadEconomica(
      codigo: '64921',
      descripcion: 'INSTITUCIONES EMISORAS DE TARJETAS DE CRÉDITO Y OTROS',
    ),
    ActividadEconomica(
      codigo: '64922',
      descripcion: 'TIPOS DE CRÉDITO NCP',
    ),
    ActividadEconomica(
      codigo: '64928',
      descripcion: 'PRESTAMISTAS Y CASAS DE EMPEÑO',
    ),
    ActividadEconomica(
      codigo: '64990',
      descripcion: 'ACTIVIDADES DE SERVICIOS FINANCIEROS, EXCEPTO LA FINANCIACIÓN DE PLANES DE SEGUROS Y DE PENSIONES N.C.P.',
    ),
    
    // SEGUROS, REASEGUROS Y FONDOS DE PENSIONES, EXCEPTO PLANES DE SEGURIDAD SOCIAL DE AFILIACIÓN OBLIGATORIA
    ActividadEconomica(
      codigo: '65110',
      descripcion: 'PLANES DE SEGUROS DE VIDA',
    ),
    ActividadEconomica(
      codigo: '65120',
      descripcion: 'PLANES DE SEGURO EXCEPTO DE VIDA',
    ),
    ActividadEconomica(
      codigo: '65199',
      descripcion: 'SEGUROS GENERALES DE TODO TIPO',
    ),
    ActividadEconomica(
      codigo: '65200',
      descripcion: 'PLANES SE SEGURO',
    ),
    ActividadEconomica(
      codigo: '65300',
      descripcion: 'PLANES DE PENSIONES',
    ),
    
    // ACTIVIDADES AUXILIARES DE LAS ACTIVIDADES DE SERVICIOS FINANCIEROS
    ActividadEconomica(
      codigo: '66110',
      descripcion: 'ADMINISTRACIÓN DE MERCADOS FINANCIEROS (BOLSA DE VALORES)',
    ),
    ActividadEconomica(
      codigo: '66120',
      descripcion: 'ACTIVIDADES BURSÁTILES (CORREDORES DE BOLSA)',
    ),
    ActividadEconomica(
      codigo: '66190',
      descripcion: 'ACTIVIDADES AUXILIARES DE LA INTERMEDIACIÓN FINANCIERA NCP',
    ),
    ActividadEconomica(
      codigo: '66210',
      descripcion: 'EVALUACIÓN DE RIESGOS Y DAÑOS',
    ),
    ActividadEconomica(
      codigo: '66220',
      descripcion: 'ACTIVIDADES DE AGENTES Y CORREDORES DE SEGUROS',
    ),
    ActividadEconomica(
      codigo: '66290',
      descripcion: 'OTRAS ACTIVIDADES AUXILIARES DE SEGUROS Y FONDOS DE PENSIONES',
    ),
    ActividadEconomica(
      codigo: '66300',
      descripcion: 'ACTIVIDADES DE ADMINISTRACIÓN DE FONDOS',
    ),
    
    // ACTIVIDADES INMOBILIARIAS
    ActividadEconomica(
      codigo: '68101',
      descripcion: 'SERVICIO DE ALQUILER Y VENTA DE LOTES EN CEMENTERIOS',
    ),
    ActividadEconomica(
      codigo: '68109',
      descripcion: 'ACTIVIDADES INMOBILIARIAS REALIZADAS CON BIENES PROPIOS O ARRENDADOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '68200',
      descripcion: 'ACTIVIDADES INMOBILIARIAS REALIZADAS A CAMBIO DE UNA RETRIBUCIÓN O POR CONTRATA',
    ),
    
    // ACTIVIDADES JURÍDICAS Y CONTABLES
    ActividadEconomica(
      codigo: '69100',
      descripcion: 'ACTIVIDADES JURÍDICAS',
    ),
    ActividadEconomica(
      codigo: '69200',
      descripcion: 'ACTIVIDADES DE CONTABILIDAD, TENEDURÍA DE LIBROS Y AUDITORÍA; ASESORAMIENTO EN MATERIA DE IMPUESTOS',
    ),
    
    // ACTIVIDADES DE OFICINAS CENTRALES; ACTIVIDADES DE CONSULTORIA EN GESTIÓN EMPRESARIAL
    ActividadEconomica(
      codigo: '70100',
      descripcion: 'ACTIVIDADES DE OFICINAS CENTRALES DE SOCIEDADES DE CARTERA',
    ),
    ActividadEconomica(
      codigo: '70200',
      descripcion: 'ACTIVIDADES DE CONSULTORÍA EN GESTIÓN EMPRESARIAL',
    ),
    
    // ACTIVIDADES DE ARQUITECTURA E INGENIERÍA; ENSAYOS Y ANÁLISIS TÉCNICOS
    ActividadEconomica(
      codigo: '71101',
      descripcion: 'SERVICIOS DE ARQUITECTURA Y PLANIFICACIÓN URBANA Y SERVICIOS CONEXOS',
    ),
    ActividadEconomica(
      codigo: '71102',
      descripcion: 'SERVICIOS DE INGENIERÍA',
    ),
    ActividadEconomica(
      codigo: '71103',
      descripcion: 'SERVICIOS DE AGRIMENSURA, TOPOGRAFÍA, CARTOGRAFÍA, PROSPECCIÓN Y GEOFÍSICA Y SERVICIOS CONEXOS',
    ),
    ActividadEconomica(
      codigo: '71200',
      descripcion: 'ENSAYOS Y ANÁLISIS TÉCNICOS',
    ),
    
    // INVESTIGACIÓN CIENTÍFICA Y DESARROLLO
    ActividadEconomica(
      codigo: '72100',
      descripcion: 'INVESTIGACIONES Y DESARROLLO EXPERIMENTAL EN EL CAMPO DE LAS CIENCIAS NATURALES Y LA INGENIERÍA',
    ),
    ActividadEconomica(
      codigo: '72199',
      descripcion: 'INVESTIGACIONES CIENTÍFICAS',
    ),
    ActividadEconomica(
      codigo: '72200',
      descripcion: 'INVESTIGACIONES Y DESARROLLO EXPERIMENTAL EN EL CAMPO DE LAS CIENCIAS SOCIALES Y LAS HUMANIDADES CIENTÍFICA Y DESARROLLO',
    ),
    
    // PUBLICIDAD Y ESTUDIOS DE MERCADO
    ActividadEconomica(
      codigo: '73100',
      descripcion: 'PUBLICIDAD',
    ),
    ActividadEconomica(
      codigo: '73200',
      descripcion: 'INVESTIGACIÓN DE MERCADOS Y REALIZACIÓN DE ENCUESTAS DE OPINIÓN PÚBLICA',
    ),
    
    // OTRAS ACTIVIDADES PROFESIONALES, CIENTÍFICAS Y TÉCNICAS
    ActividadEconomica(
      codigo: '74100',
      descripcion: 'ACTIVIDADES DE DISEÑO ESPECIALIZADO',
    ),
    ActividadEconomica(
      codigo: '74200',
      descripcion: 'ACTIVIDADES DE FOTOGRAFÍA',
    ),
    ActividadEconomica(
      codigo: '74900',
      descripcion: 'SERVICIOS PROFESIONALES Y CIENTÍFICOS NCP',
    ),
    
    // ACTIVIDADES VETERINARIAS
    ActividadEconomica(
      codigo: '75000',
      descripcion: 'ACTIVIDADES VETERINARIAS',
    ),
    
    // ACTIVIDADES DE ALQUILER Y ARRENDAMIENTO
    ActividadEconomica(
      codigo: '77101',
      descripcion: 'ALQUILER DE EQUIPO DE TRANSPORTE TERRESTRE',
    ),
    ActividadEconomica(
      codigo: '77102',
      descripcion: 'ALQUILER DE EQUIPO DE TRANSPORTE ACUÁTICO',
    ),
    ActividadEconomica(
      codigo: '77103',
      descripcion: 'ALQUILER DE EQUIPO DE TRANSPORTE POR VÍA AÉREA',
    ),
    ActividadEconomica(
      codigo: '77210',
      descripcion: 'ALQUILER Y ARRENDAMIENTO DE EQUIPO DE RECREO Y DEPORTIVO',
    ),
    ActividadEconomica(
      codigo: '77220',
      descripcion: 'ALQUILER DE CINTAS DE VIDEO Y DISCOS',
    ),
    ActividadEconomica(
      codigo: '77290',
      descripcion: 'ALQUILER DE OTROS EFECTOS PERSONALES Y ENSERES DOMÉSTICOS',
    ),
    ActividadEconomica(
      codigo: '77300',
      descripcion: 'ALQUILER DE MAQUINARIA Y EQUIPO',
    ),
    ActividadEconomica(
      codigo: '77400',
      descripcion: 'ARRENDAMIENTO DE PRODUCTOS DE PROPIEDAD INTELECTUAL',
    ),
    
    // ACTIVIDADES DE EMPLEO
    ActividadEconomica(
      codigo: '78100',
      descripcion: 'OBTENCIÓN Y DOTACIÓN DE PERSONAL',
    ),
    ActividadEconomica(
      codigo: '78200',
      descripcion: 'ACTIVIDADES DE LAS AGENCIAS DE TRABAJO TEMPORAL',
    ),
    ActividadEconomica(
      codigo: '78300',
      descripcion: 'DOTACIÓN DE RECURSOS HUMANOS Y GESTIÓN; GESTIÓN DE LAS FUNCIONES DE RECURSOS HUMANOS',
    ),
    
    // ACTIVIDADES DE AGENCIAS DE VIAJES, OPERADORES TURÍSTICOS Y OTROS SERVICIOS DE RESERVA Y ACTIVIDADES CONEXAS
    ActividadEconomica(
      codigo: '79110',
      descripcion: 'ACTIVIDADES DE AGENCIAS DE VIAJES Y ORGANIZADORES DE VIAJES; ACTIVIDADES DE ASISTENCIA A TURISTAS',
    ),
    ActividadEconomica(
      codigo: '79120',
      descripcion: 'ACTIVIDADES DE LOS OPERADORES TURÍSTICOS',
    ),
    ActividadEconomica(
      codigo: '79900',
      descripcion: 'OTROS SERVICIOS DE RESERVAS Y ACTIVIDADES RELACIONADAS',
    ),
    
    // ACTIVIDADES DE INVESTIGACIÓN Y SEGURIDAD
    ActividadEconomica(
      codigo: '80100',
      descripcion: 'SERVICIOS DE SEGURIDAD PRIVADOS',
    ),
    ActividadEconomica(
      codigo: '80201',
      descripcion: 'ACTIVIDADES DE SERVICIOS DE SISTEMAS DE SEGURIDAD',
    ),
    ActividadEconomica(
      codigo: '80202',
      descripcion: 'ACTIVIDADES PARA LA PRESTACIÓN DE SISTEMAS DE SEGURIDAD',
    ),
    ActividadEconomica(
      codigo: '80300',
      descripcion: 'ACTIVIDADES DE INVESTIGACIÓN',
    ),
    
    // ACTIVIDADES DE SERVICIOS A EDIFICIOS Y PAISAJISMO
    ActividadEconomica(
      codigo: '81100',
      descripcion: 'ACTIVIDADES COMBINADAS DE MANTENIMIENTO DE EDIFICIOS E INSTALACIONES',
    ),
    ActividadEconomica(
      codigo: '81210',
      descripcion: 'LIMPIEZA GENERAL DE EDIFICIOS',
    ),
    ActividadEconomica(
      codigo: '81290',
      descripcion: 'OTRAS ACTIVIDADES COMBINADAS DE MANTENIMIENTO DE EDIFICIOS E INSTALACIONES NCP',
    ),
    ActividadEconomica(
      codigo: '81300',
      descripcion: 'SERVICIO DE JARDINERÍA',
    ),
    
    // ACTIVIDADES ADMINISTRATIVAS Y DE APOYO DE OFICINAS Y OTRAS ACTIVIDADES DE APOYO A LAS EMPRESAS
    ActividadEconomica(
      codigo: '82110',
      descripcion: 'SERVICIOS ADMINISTRATIVOS DE OFICINAS',
    ),
    ActividadEconomica(
      codigo: '82190',
      descripcion: 'SERVICIO DE FOTOCOPIADO Y SIMILARES, EXCEPTO EN IMPRENTAS',
    ),
    ActividadEconomica(
      codigo: '82200',
      descripcion: 'ACTIVIDADES DE LAS CENTRALES DE LLAMADAS (CALL CENTER)',
    ),
    ActividadEconomica(
      codigo: '82300',
      descripcion: 'ORGANIZACIÓN DE CONVENCIONES Y FERIAS DE NEGOCIOS',
    ),
    ActividadEconomica(
      codigo: '82910',
      descripcion: 'ACTIVIDADES DE AGENCIAS DE COBRO Y OFICINAS DE CRÉDITO',
    ),
    ActividadEconomica(
      codigo: '82921',
      descripcion: 'SERVICIOS DE ENVASE Y EMPAQUE DE PRODUCTOS ALIMENTICIOS',
    ),
    ActividadEconomica(
      codigo: '82922',
      descripcion: 'SERVICIOS DE ENVASE Y EMPAQUE DE PRODUCTOS MEDICINALES',
    ),
    ActividadEconomica(
      codigo: '82929',
      descripcion: 'SERVICIO DE ENVASE Y EMPAQUE NCP',
    ),
    ActividadEconomica(
      codigo: '82990',
      descripcion: 'ACTIVIDADES DE APOYO EMPRESARIALES NCP',
    ),
    
    // ADMINISTRACIÓN PÚBLICA Y DEFENSA; PLANES DE SEGURIDAD SOCIAL DE AFILIACIÓN OBLIGATORIA
    ActividadEconomica(
      codigo: '84110',
      descripcion: 'ACTIVIDADES DE LA ADMINISTRACIÓN PÚBLICA EN GENERAL',
    ),
    ActividadEconomica(
      codigo: '84111',
      descripcion: 'ALCALDÍAS MUNICIPALES',
    ),
    ActividadEconomica(
      codigo: '84120',
      descripcion: 'REGULACIÓN DE LAS ACTIVIDADES DE PRESTACIÓN DE SERVICIOS SANITARIOS, EDUCATIVOS, CULTURALES Y OTROS SERVICIOS SOCIALES, EXCEPTO SEGURIDAD SOCIAL',
    ),
    ActividadEconomica(
      codigo: '84130',
      descripcion: 'REGULACIÓN Y FACILITACIÓN DE LA ACTIVIDAD ECONÓMICA',
    ),
    ActividadEconomica(
      codigo: '84210',
      descripcion: 'ACTIVIDADES DE ADMINISTRACIÓN Y FUNCIONAMIENTO DEL MINISTERIO DE RELACIONES EXTERIORES',
    ),
    ActividadEconomica(
      codigo: '84220',
      descripcion: 'ACTIVIDADES DE DEFENSA',
    ),
    ActividadEconomica(
      codigo: '84230',
      descripcion: 'ACTIVIDADES DE MANTENIMIENTO DEL ORDEN PÚBLICO Y DE SEGURIDAD',
    ),
    ActividadEconomica(
      codigo: '84300',
      descripcion: 'ACTIVIDADES DE PLANES DE SEGURIDAD SOCIAL DE AFILIACIÓN OBLIGATORIA',
    ),
    
    // ENSEÑANZA
    ActividadEconomica(
      codigo: '85101',
      descripcion: 'GUARDERÍA EDUCATIVA',
    ),
    ActividadEconomica(
      codigo: '85102',
      descripcion: 'ENSEÑANZA PREESCOLAR O PARVULARIA',
    ),
    ActividadEconomica(
      codigo: '85103',
      descripcion: 'ENSEÑANZA PRIMARIA',
    ),
    ActividadEconomica(
      codigo: '85104',
      descripcion: 'SERVICIO DE EDUCACIÓN PREESCOLAR Y PRIMARIA INTEGRADA',
    ),
    ActividadEconomica(
      codigo: '85211',
      descripcion: 'ENSEÑANZA SECUNDARIA TERCER CICLO (7°, 8° Y 9°)',
    ),
    ActividadEconomica(
      codigo: '85212',
      descripcion: 'ENSEÑANZA SECUNDARIA DE FORMACIÓN GENERAL BACHILLERATO',
    ),
    ActividadEconomica(
      codigo: '85221',
      descripcion: 'ENSEÑANZA SECUNDARIA DE FORMACIÓN TÉCNICA Y PROFESIONAL',
    ),
    ActividadEconomica(
      codigo: '85222',
      descripcion: 'ENSEÑANZA SECUNDARIA DE FORMACIÓN TÉCNICA Y PROFESIONAL INTEGRADA CON ENSEÑANZA PRIMARIA',
    ),
    ActividadEconomica(
      codigo: '85301',
      descripcion: 'ENSEÑANZA SUPERIOR UNIVERSITARIA',
    ),
    ActividadEconomica(
      codigo: '85302',
      descripcion: 'ENSEÑANZA SUPERIOR NO UNIVERSITARIA',
    ),
    ActividadEconomica(
      codigo: '85303',
      descripcion: 'ENSEÑANZA SUPERIOR INTEGRADA A EDUCACIÓN SECUNDARIA Y/O PRIMARIA',
    ),
    ActividadEconomica(
      codigo: '85410',
      descripcion: 'EDUCACIÓN DEPORTIVA Y RECREATIVA',
    ),
    ActividadEconomica(
      codigo: '85420',
      descripcion: 'EDUCACIÓN CULTURAL',
    ),
    ActividadEconomica(
      codigo: '85490',
      descripcion: 'OTROS TIPOS DE ENSEÑANZA N.C.P.',
    ),
    ActividadEconomica(
      codigo: '85499',
      descripcion: 'ENSEÑANZA FORMAL',
    ),
    ActividadEconomica(
      codigo: '85500',
      descripcion: 'SERVICIOS DE APOYO A LA ENSEÑANZA',
    ),
    
    // ACTIVIDADES DE ATENCIÓN DE LA SALUD HUMANA
    ActividadEconomica(
      codigo: '86100',
      descripcion: 'ACTIVIDADES DE HOSPITALES',
    ),
    ActividadEconomica(
      codigo: '86201',
      descripcion: 'CLÍNICAS MÉDICAS',
    ),
    ActividadEconomica(
      codigo: '86202',
      descripcion: 'SERVICIOS DE ODONTOLOGÍA',
    ),
    ActividadEconomica(
      codigo: '86203',
      descripcion: 'SERVICIOS MÉDICOS',
    ),
    ActividadEconomica(
      codigo: '86901',
      descripcion: 'SERVICIOS DE ANÁLISIS Y ESTUDIOS DE DIAGNÓSTICO',
    ),
    ActividadEconomica(
      codigo: '86902',
      descripcion: 'ACTIVIDADES DE ATENCIÓN DE LA SALUD HUMANA',
    ),
    ActividadEconomica(
      codigo: '86909',
      descripcion: 'OTROS SERVICIO RELACIONADOS CON LA SALUD NCP',
    ),
    
    // ACTIVIDADES DE ATENCIÓN DE ENFERMERÍA EN INSTITUCIONES
    ActividadEconomica(
      codigo: '87100',
      descripcion: 'RESIDENCIAS DE ANCIANOS CON ATENCIÓN DE ENFERMERÍA',
    ),
    ActividadEconomica(
      codigo: '87200',
      descripcion: 'INSTITUCIONES DEDICADAS AL TRATAMIENTO DEL RETRASO MENTAL, PROBLEMAS DE SALUD MENTAL Y EL USO INDEBIDO DE SUSTANCIAS NOCIVAS',
    ),
    ActividadEconomica(
      codigo: '87300',
      descripcion: 'INSTITUCIONES DEDICADAS AL CUIDADO DE ANCIANOS Y DISCAPACITADOS',
    ),
    ActividadEconomica(
      codigo: '87900',
      descripcion: 'ACTIVIDADES DE ASISTENCIA A NIÑOS Y JÓVENES',
    ),
    ActividadEconomica(
      codigo: '87901',
      descripcion: 'OTRAS ACTIVIDADES DE ATENCIÓN EN INSTITUCIONES',
    ),
    
    // ACTIVIDADES DE ASISTENCIA SOCIAL SIN ALOJAMIENTO
    ActividadEconomica(
      codigo: '88100',
      descripcion: 'ACTIVIDADES DE ASISTENCIA SOCIALES SIN ALOJAMIENTO PARA ANCIANOS Y DISCAPACITADOS',
    ),
    ActividadEconomica(
      codigo: '88900',
      descripcion: 'SERVICIOS SOCIALES SIN ALOJAMIENTO NCP',
    ),
    
    // ACTIVIDADES CREATIVAS ARTÍSTICAS Y DE ESPARCIMIENTO
    ActividadEconomica(
      codigo: '90000',
      descripcion: 'ACTIVIDADES CREATIVAS ARTÍSTICAS Y DE ESPARCIMIENTO',
    ),
    
    // ACTIVIDADES BIBLIOTECAS, ARCHIVOS, MUSEOS Y OTRAS ACTIVIDADES CULTURALES
    ActividadEconomica(
      codigo: '91010',
      descripcion: 'ACTIVIDADES DE BIBLIOTECAS Y ARCHIVOS',
    ),
    ActividadEconomica(
      codigo: '91020',
      descripcion: 'ACTIVIDADES DE MUSEOS Y PRESERVACIÓN DE LUGARES Y EDIFICIOS HISTÓRICOS',
    ),
    ActividadEconomica(
      codigo: '91030',
      descripcion: 'ACTIVIDADES DE JARDINES BOTÁNICOS, ZOOLÓGICOS Y DE RESERVAS NATURALES',
    ),
    
    // ACTIVIDADES DE JUEGOS DE AZAR Y APUESTAS
    ActividadEconomica(
      codigo: '92000',
      descripcion: 'ACTIVIDADES DE JUEGOS Y APUESTAS',
    ),
    
    // ACTIVIDADES DEPORTIVAS, DE ESPARCIMIENTO Y RECREATIVAS
    ActividadEconomica(
      codigo: '93110',
      descripcion: 'GESTIÓN DE INSTALACIONES DEPORTIVAS',
    ),
    ActividadEconomica(
      codigo: '93120',
      descripcion: 'ACTIVIDADES DE CLUBES DEPORTIVOS',
    ),
    ActividadEconomica(
      codigo: '93190',
      descripcion: 'OTRAS ACTIVIDADES DEPORTIVAS',
    ),
    ActividadEconomica(
      codigo: '93210',
      descripcion: 'ACTIVIDADES DE PARQUES DE ATRACCIONES Y PARQUES TEMÁTICOS',
    ),
    ActividadEconomica(
      codigo: '93291',
      descripcion: 'DISCOTECAS Y SALAS DE BAILE',
    ),
    ActividadEconomica(
      codigo: '93298',
      descripcion: 'CENTROS VACACIONALES',
    ),
    ActividadEconomica(
      codigo: '93299',
      descripcion: 'ACTIVIDADES DE ESPARCIMIENTO NCP',
    ),
    
    // ACTIVIDADES DE ASOCIACIONES
    ActividadEconomica(
      codigo: '94110',
      descripcion: 'ACTIVIDADES DE ORGANIZACIONES EMPRESARIALES Y DE EMPLEADORES',
    ),
    ActividadEconomica(
      codigo: '94120',
      descripcion: 'ACTIVIDADES DE ORGANIZACIONES PROFESIONALES',
    ),
    ActividadEconomica(
      codigo: '94200',
      descripcion: 'ACTIVIDADES DE SINDICATOS',
    ),
    ActividadEconomica(
      codigo: '94910',
      descripcion: 'ACTIVIDADES DE ORGANIZACIONES RELIGIOSAS',
    ),
    ActividadEconomica(
      codigo: '94920',
      descripcion: 'ACTIVIDADES DE ORGANIZACIONES POLÍTICAS',
    ),
    ActividadEconomica(
      codigo: '94990',
      descripcion: 'ACTIVIDADES DE ASOCIACIONES N.C.P.',
    ),
    
    // REPARACIÓN DE COMPUTADORAS Y DE EFECTOS PERSONALES Y ENSERES DOMÉSTICOS
    ActividadEconomica(
      codigo: '95110',
      descripcion: 'REPARACIÓN DE COMPUTADORAS Y EQUIPO PERIFÉRICO',
    ),
    ActividadEconomica(
      codigo: '95120',
      descripcion: 'REPARACIÓN DE EQUIPO DE COMUNICACIÓN',
    ),
    ActividadEconomica(
      codigo: '95210',
      descripcion: 'REPARACIÓN DE APARATOS ELECTRÓNICOS DE CONSUMO',
    ),
    ActividadEconomica(
      codigo: '95220',
      descripcion: 'REPARACIÓN DE APARATOS DOMÉSTICO Y EQUIPO DE HOGAR Y JARDÍN',
    ),
    ActividadEconomica(
      codigo: '95230',
      descripcion: 'REPARACIÓN DE CALZADO Y ARTÍCULOS DE CUERO',
    ),
    ActividadEconomica(
      codigo: '95240',
      descripcion: 'REPARACIÓN DE MUEBLES Y ACCESORIOS PARA EL HOGAR',
    ),
    ActividadEconomica(
      codigo: '95291',
      descripcion: 'REPARACIÓN DE INSTRUMENTOS MUSICALES',
    ),
    ActividadEconomica(
      codigo: '95292',
      descripcion: 'SERVICIOS DE CERRAJERÍA Y COPIADO DE LLAVES',
    ),
    ActividadEconomica(
      codigo: '95293',
      descripcion: 'REPARACIÓN DE JOYAS Y RELOJES',
    ),
    ActividadEconomica(
      codigo: '95294',
      descripcion: 'REPARACIÓN DE BICICLETAS, SILLAS DE RUEDAS Y RODADOS N.C.P.',
    ),
    ActividadEconomica(
      codigo: '95299',
      descripcion: 'REPARACIONES DE ENSERES PERSONALES N.C.P.',
    ),
    
    // OTRAS ACTIVIDADES DE SERVICIOS PERSONALES
    ActividadEconomica(
      codigo: '96010',
      descripcion: 'LAVADO Y LIMPIEZA DE PRENDAS DE TELA Y DE PIEL, INCLUSO LA LIMPIEZA EN SECO',
    ),
    ActividadEconomica(
      codigo: '96020',
      descripcion: 'PELUQUERÍA Y OTROS TRATAMIENTOS DE BELLEZA',
    ),
    ActividadEconomica(
      codigo: '96030',
      descripcion: 'POMPAS FÚNEBRES Y ACTIVIDADES CONEXAS',
    ),
    ActividadEconomica(
      codigo: '96091',
      descripcion: 'SERVICIOS DE SAUNA Y OTROS SERVICIOS PARA LA ESTÉTICA CORPORAL N.C.P.',
    ),
    ActividadEconomica(
      codigo: '96092',
      descripcion: 'SERVICIOS N.C.P.',
    ),
    
    // ACTIVIDAD DE LOS HOGARES EN CALIDAD DE EMPLEADORES DE PERSONAL DOMESTICO
    ActividadEconomica(
      codigo: '97000',
      descripcion: 'ACTIVIDAD DE LOS HOGARES EN CALIDAD DE EMPLEADORES DE PERSONAL DOMÉSTICO',
    ),
    
    // ACTIVIDADES INDIFERENCIADAS DE PRODUCCIÓN DE BIENES Y SERVICIOS DE LOS HOGARES PARA USO PROPIO
    ActividadEconomica(
      codigo: '98100',
      descripcion: 'ACTIVIDADES INDIFERENCIADAS DE PRODUCCIÓN DE BIENES DE LOS HOGARES PRIVADOS PARA USO PROPIO',
    ),
    ActividadEconomica(
      codigo: '98200',
      descripcion: 'ACTIVIDADES INDIFERENCIADAS DE PRODUCCIÓN DE SERVICIOS DE LOS HOGARES PRIVADOS PARA USO PROPIO',
    ),
    
    // ACTIVIDADES DE ORGANIZACIONES Y ÓRGANOS EXTRATERRITORIALES
    ActividadEconomica(
      codigo: '99000',
      descripcion: 'ACTIVIDADES DE ORGANIZACIONES Y ÓRGANOS EXTRATERRITORIALES',
    ),
    
    // EMPLEADOS Y OTRAS PERSONAS NATURALES
    ActividadEconomica(
      codigo: '10001',
      descripcion: 'EMPLEADOS',
    ),
    ActividadEconomica(
      codigo: '10002',
      descripcion: 'PENSIONADO',
    ),
    ActividadEconomica(
      codigo: '10003',
      descripcion: 'ESTUDIANTE',
    ),
    ActividadEconomica(
      codigo: '10004',
      descripcion: 'DESEMPLEADO',
    ),
    ActividadEconomica(
      codigo: '10005',
      descripcion: 'OTROS',
    ),
    ActividadEconomica(
      codigo: '10006',
      descripcion: 'COMERCIANTE',
    ),
  ];

  // Método para buscar actividades
  static List<ActividadEconomica> buscar(String query) {
    if (query.isEmpty) {
      // Retornar los primeros 15 si no hay búsqueda
      return actividades.take(15).toList();
    }
    
    final lowerQuery = query.toLowerCase();
    final resultados = actividades.where((act) {
      return act.codigo.contains(query) ||
          act.descripcion.toLowerCase().contains(lowerQuery);
    }).toList();
    
    // Retornar primeros 15 resultados de la búsqueda
    return resultados.take(15).toList();
  }

  // Método para obtener una actividad por código
  static ActividadEconomica? obtenerPorCodigo(String codigo) {
    try {
      return actividades.firstWhere((act) => act.codigo == codigo);
    } catch (e) {
      return null;
    }
  }
}