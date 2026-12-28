pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/SettingsCatalog.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../singletons" as QsSingletons
import "../yemi/settingspages/barisland.js" as BarIsland
Singleton{
 id:root
 property var rawPages:[]
 readonly property bool hasBattery:!!UPower.displayDevice?.isLaptopBattery || internalBattery
 property bool internalBattery:false
 Process{
  running:true
  command:['sh','-c','for b in /sys/class/power_supply/*; do [ "$(cat "$b/type" 2>/dev/null)" = Battery ] && [ "$(cat "$b/scope" 2>/dev/null)" != Device ] && exit 0; done; exit 1']
  onExited:code=>root.internalBattery=code===0
 }
 // YEMI-Shell: pages shown. Quickintosh style (Flags.barStyle): all of theirs, like upstream when
 // Quickintosh is the active desktop. Pill and island styles: SETTINGS_PAGES (qi/tools/qi-yemi.py).
 readonly property bool allPages:QsSingletons.Flags.barStyle==="quickintosh"
 readonly property var yemiPages:['appearance','notifications','sound','sound-advanced','focus','wifi','bluetooth','weather','about']
 readonly property var pages:rawPages.filter(page=>BarIsland.shows(page,QsSingletons.Flags.barStyle) && (allPages || page.styles || yemiPages.includes(page.id))).map(page=>{
  const desktop=page.id==='battery' && !hasBattery
  return Object.assign({},page,{terms:BarIsland.terms(page,QsSingletons.Flags.barStyle),parent:!allPages && page.id==='weather' ? undefined:page.parent,legacy:!allPages && page.id==='appearance' ? undefined:page.legacy,title:I18n.tr(desktop ? 'Energy' : page.title),icon:desktop || yemiPages.includes(page.id) ? '../yemi/settings/'+(desktop ? 'energy':page.id)+'.svg':page.icon})
 })
 readonly property var groups:[ // YEMI-Shell: Bar & Island first
  ['bar-island'],['account'],['wifi','bluetooth','network','vpn','battery'],
  ['general','accessibility','appearance','ai','desktop','displays','spotlight','wallpaper'],
  ['notifications','sound','focus','activity'],['lock','privacy','passwords','users','accounts'],
  ['keyboard','trackpad','mouse','printers'],['widgets','capture','compositor','about']
 ]
 readonly property var sidebar:{
  const rows=[]
  groups.forEach((ids,index)=>ids.forEach(id=>{
   const entry=page(id)
   if(entry && !entry.parent)rows.push(Object.assign({},entry,{group:index}))
  }))
  return rows.concat(pages.filter(entry=>!entry.parent && !rows.some(row=>row.id===entry.id)))
 }
 FileView{path:(Quickshell.shellDir + "/qi")+'/settingsapp/catalog.json';onLoaded:{try{root.rawPages=BarIsland.catalog(JSON.parse(text()))}catch(error){console.warn('Settings catalog:',error)}}}
 function page(id){return pages.find(item=>item.id===id) || null}
 function resolve(id){if(id==='glass')id='appearance';const aliases=Object.assign({AccountPage:'account',GeneralPage:'general',AppearancePage:'appearance',SoundPage:'sound',NotificationsPage:'notifications'},BarIsland.ALIASES);return page(id)?.id || aliases[id] || pages.find(item=>item.legacy===id)?.id || pages[0]?.id || 'appearance'}
 function childPages(id){return pages.filter(item=>item.parent===id)}
 function parentPage(id){const item=page(id);return item?.parent || id}
 function fold(value){const text=String(value || '').toLowerCase();return text.normalize ? text.normalize('NFD').replace(/[\u0300-\u036f]/g,''):text}
 function search(query){
  const needle=fold(query).trim(),words=needle.split(/\s+/)
  if(!needle)return []
  const results=[]
  for(const entry of pages){
   const title=fold(entry.title)
   const terms=(entry.terms || []).filter(term=>{
    const label=fold(I18n.tr(term))
    return words.every(word=>label.includes(word) || title.includes(word)) && words.some(word=>label.includes(word))
   })
   if(!terms.length && !words.every(word=>fold(entry.title+' '+entry.keywords).includes(word)))continue
   results.push(Object.assign({},entry,{term:'',group:entry.id}))
   for(const term of terms){
    if(fold(I18n.tr(term))!==title)results.push(Object.assign({},entry,{term:term,group:entry.id}))
   }
  }
  return results
 }
}
