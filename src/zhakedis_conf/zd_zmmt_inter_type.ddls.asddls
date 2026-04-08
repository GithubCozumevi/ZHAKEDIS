@EndUserText.label: 'Kesinti Türü Bakım Tablosu kopyala'
define abstract entity ZD_zmmt_inter_type
{
  @EndUserText.label: 'Yeni Kesinti Türü'
  @UI.defaultValue: #( 'ELEMENT_OF_REFERENCED_ENTITY: Interruptiontype' )
  Interruptiontype : ZMMD_INTERRUPTIONTYPE;
}
