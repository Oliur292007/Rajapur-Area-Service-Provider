import {createClient} from 'https://esm.sh/@supabase/supabase-js@2';
const db=createClient('https://kapuhxccffmjgeszixxh.supabase.co','sb_publishable_pr-6-lthGkKlq8RNoxwmqg_X4pqblAV');
const params=new URLSearchParams(location.search),placeId=params.get('id')||'';
const $=id=>document.getElementById(id),esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const safeUrl=v=>{try{const u=new URL(String(v||''),location.origin);return ['http:','https:'].includes(u.protocol)?u.href:'';}catch{return '';}};
let lang=localStorage.getItem('rasp-language')||'en',place=null,listing=null,images=[];
const categories={heritage:['Heritage','ঐতিহ্য'],historical_place:['Historical Places','ঐতিহাসিক স্থান'],tourism:['Tourist Spots','পর্যটন স্থান'],religious_site:['Religious Places','ধর্মীয় স্থান'],natural_site:['Natural Places','প্রাকৃতিক স্থান'],other:['Other','অন্যান্য']};
const words={
en:{skip:'Skip to content',navHome:'Home',navAbout:'About',navEmergency:'Emergency',themeLabel:'Theme',themeSystem:'System',themeLight:'Light',themeDark:'Dark',menu:'Menu',places:'Places & Heritage',importantLocations:'Important Locations',history:'History & background',aboutPlace:'About this place',gallery:'Photo gallery',locationMap:'Location map',visitorInfo:'Visitor information',backPlaces:'Back to Places & Heritage',footerAbout:'Connecting people with the information and services that matter locally.',quickLinks:'Quick links',contact:'Contact',upazilaSite:'Rajapur Upazila',invalid:'This place link is invalid or unavailable.',loadError:'Place information could not be loaded. Please try again later.',address:'Address',bestTime:'Best time to visit',howToReach:'How to reach',tips:'Visitor tips',facilities:'Facilities',openingHours:'Opening hours',phone:'Contact',website:'Official website',viewMap:'Open in Google Maps',source:'Information source',noDetails:'More visitor information will be added after verification.',noHistory:'Historical information has not been added yet.'},
bn:{skip:'মূল কনটেন্টে যান',navHome:'হোম',navAbout:'পরিচিতি',navEmergency:'জরুরি সেবা',themeLabel:'রঙের ধরন',themeSystem:'ডিভাইস অনুযায়ী',themeLight:'উজ্জ্বল',themeDark:'অন্ধকার',menu:'মেনু',places:'দর্শনীয় স্থান ও ঐতিহ্য',importantLocations:'গুরুত্বপূর্ণ স্থান',history:'ইতিহাস ও পটভূমি',aboutPlace:'স্থানটি সম্পর্কে',gallery:'ছবির গ্যালারি',locationMap:'অবস্থান মানচিত্র',visitorInfo:'দর্শনার্থীদের তথ্য',backPlaces:'Places & Heritage-এ ফিরুন',footerAbout:'রাজাপুরের মানুষকে প্রয়োজনীয় স্থানীয় তথ্য ও সেবার সঙ্গে যুক্ত করার উদ্যোগ।',quickLinks:'প্রয়োজনীয় লিংক',contact:'যোগাযোগ',upazilaSite:'রাজাপুর উপজেলা পরিষদ',invalid:'স্থানটির লিংক সঠিক নয় অথবা পাওয়া যায়নি।',loadError:'স্থানটির তথ্য আনা যাচ্ছে না। কিছুক্ষণ পর আবার চেষ্টা করুন।',address:'ঠিকানা',bestTime:'ভ্রমণের উপযুক্ত সময়',howToReach:'কীভাবে যাবেন',tips:'দর্শনার্থীদের পরামর্শ',facilities:'সুযোগ-সুবিধা',openingHours:'খোলার সময়',phone:'যোগাযোগ',website:'ওয়েবসাইট',viewMap:'Google Maps-এ দেখুন',source:'তথ্যের উৎস',noDetails:'যাচাইয়ের পর দর্শনার্থীদের আরও তথ্য যুক্ত করা হবে।',noHistory:'এখনো ঐতিহাসিক তথ্য যোগ করা হয়নি.'}
};
const t=k=>words[lang][k]||k;
function theme(v){const x=v==='system'?(matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light'):v;document.documentElement.dataset.theme=x;document.documentElement.style.colorScheme=x;}
function textBlock(value){if(!value)return '';const clean=String(value).replace(/\\r\\n/g,'\n').replace(/\\n/g,'\n').replace(/\\r/g,'\n').replace(/\r\n/g,'\n').replace(/\s+$/gm,'').trim();return clean.split(/\n\s*\n/).map(part=>part.trim()).filter(Boolean).map(part=>'<p>'+esc(part)+'</p>').join('');}
function fact(label,value){return value?'<div class="place-detail-fact"><strong>'+esc(label)+'</strong><span>'+esc(value)+'</span></div>':'';}
function applyLanguage(){
 document.documentElement.lang=lang;document.body.lang=lang;
 document.querySelectorAll('[data-i18n]').forEach(e=>{const k=e.dataset.i18n;if(words[lang][k])e.textContent=words[lang][k];});
 $('languageToggle').textContent=lang==='en'?'বাংলা':'English';
 if(place)render();
}
function render(){
 const cat=categories[place.place_type]||[place.place_type,place.place_type];
 $('placeCategory').textContent=cat[lang==='bn'?1:0];$('placeTitle').textContent=place.name;$('breadcrumbPlace').textContent=place.name;
 document.title=place.name+' | Rajapur Area Services';
 $('placeAddress').textContent=place.address||'';
 $('placeDescription').textContent=place.description||'';
 const cover=safeUrl(place.cover_image_url||listing?.cover_image_url);
 if(cover){$('placeCover').src=cover;$('placeCover').hidden=false;}else $('placeCover').hidden=true;
 $('historyPanel').hidden=!place.historical_details;$('placeHistory').innerHTML=textBlock(place.historical_details);
 $('descriptionPanel').hidden=!place.description;$('placeAbout').innerHTML=textBlock(place.description);
 const galleryUrls=[...new Set([...(Array.isArray(place.gallery_urls)?place.gallery_urls:[]),...images.map(x=>x.image_url)].map(safeUrl).filter(Boolean))].filter(x=>x!==cover);
 $('galleryPanel').hidden=!galleryUrls.length;$('placeGallery').innerHTML=galleryUrls.map((url,i)=>'<img src="'+esc(url)+'" alt="'+esc(place.name)+' '+(i+1)+'" loading="lazy">').join('');
 const lat=place.latitude,lon=place.longitude,hasCoords=lat!==null&&lon!==null&&Number.isFinite(Number(lat))&&Number.isFinite(Number(lon));
 $('mapPanel').hidden=!hasCoords;
 if(hasCoords){$('placeMap').src='https://www.google.com/maps?q='+encodeURIComponent(lat+','+lon)+'&output=embed';$('placeMap').title=place.name+' map';}
 const hours=place.opening_hours&&Object.keys(place.opening_hours).length?JSON.stringify(place.opening_hours,null,2):'';
 const facts=[
  fact(t('address'),place.address),
  fact(t('bestTime'),place.best_time_to_visit),
  fact(t('howToReach'),place.how_to_reach),
  fact(t('tips'),place.visitor_tips),
  fact(t('facilities'),place.facilities),
  fact(t('openingHours'),hours),
  fact(t('phone'),listing?.phone),
  fact(t('website'),listing?.website_url)
 ].filter(Boolean);
 $('placeFacts').innerHTML=facts.join('')||'<p>'+t('noDetails')+'</p>';
 const actions=[];
 if(hasCoords)actions.push('<a href="https://www.google.com/maps?q='+encodeURIComponent(lat+','+lon)+'" target="_blank" rel="noopener noreferrer">'+t('viewMap')+'</a>');
 if(listing?.phone)actions.push('<a href="tel:'+esc(listing.phone.replace(/[^+0-9]/g,''))+'">'+t('phone')+'</a>');
 if(safeUrl(listing?.website_url))actions.push('<a href="'+esc(safeUrl(listing.website_url))+'" target="_blank" rel="noopener noreferrer">'+t('website')+'</a>');
 if(safeUrl(listing?.source_url))actions.push('<a href="'+esc(safeUrl(listing.source_url))+'" target="_blank" rel="noopener noreferrer">'+t('source')+'</a>');
 $('placeActions').innerHTML=actions.join('');
}
async function init(){
 const ts=$('themeSelect');ts.value=localStorage.getItem('rasp-theme')||'system';theme(ts.value);ts.addEventListener('change',()=>{localStorage.setItem('rasp-theme',ts.value);theme(ts.value);});
 $('languageToggle').addEventListener('click',()=>{lang=lang==='en'?'bn':'en';localStorage.setItem('rasp-language',lang);applyLanguage();});
 const menu=$('menuToggle'),nav=$('mobileNav');menu.addEventListener('click',()=>{const open=menu.getAttribute('aria-expanded')==='true';menu.setAttribute('aria-expanded',String(!open));nav.hidden=open;});
 nav.querySelectorAll('a').forEach(a=>a.addEventListener('click',()=>{nav.hidden=true;menu.setAttribute('aria-expanded','false');}));
 $('currentYear').textContent=new Date().getFullYear();matchMedia('(prefers-color-scheme: dark)').addEventListener?.('change',()=>{if((localStorage.getItem('rasp-theme')||'system')==='system')theme('system');});
 applyLanguage();
 if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(placeId)){$('directoryStatus').textContent=t('invalid');return;}
 try{
  const res=await db.from('places').select('id,place_type,name,description,historical_details,address,latitude,longitude,opening_hours,how_to_reach,best_time_to_visit,visitor_tips,facilities,cover_image_url,gallery_urls,listing_id').eq('id',placeId).eq('is_active',true).neq('place_type','important_location').maybeSingle();
  if(res.error)throw res.error;if(!res.data)throw new Error('Place not found');place=res.data;
  if(place.listing_id){
   const l=await db.from('listings').select('id,phone,email,website_url,cover_image_url,source_label,source_url').eq('id',place.listing_id).eq('status','published').maybeSingle();
   if(l.error)throw l.error;listing=l.data;
   if(listing){const pics=await db.from('listing_images').select('image_url,alt_text,sort_order').eq('listing_id',place.listing_id).order('sort_order');if(!pics.error)images=pics.data||[];}
  }
  applyLanguage();
 }catch(error){console.error('Place detail load failed',error);$('directoryStatus').textContent=t('loadError');}
}
init();
