// ⚠️ این فایل از admin-panel/panel.html ساخته می‌شود (python3 admin-panel/build.py). فقط رابط؛ بدونِ داده.
export const PANEL_HTML = `<!doctype html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="robots" content="noindex,nofollow">
<title>All Ling One Admin</title>
<style nonce="__NONCE__">
:root{--bg:#f4f1e8;--card:#fff;--ink:#1d2b28;--mut:#6b7b77;--line:#e3ded0;--acc:#c79a2c;--acc2:#1f4a43;--bad:#b3392f;--ok:#2e7d5b;--c1:#c79a2c;--c2:#1f4a43;--c3:#4a7bb5;--c4:#a8508f;--c5:#d1703a;--c6:#5a9c6b;--c7:#7a6bb0;--c8:#8d8d8d}
@media (prefers-color-scheme:dark){:root{--bg:#11191a;--card:#1a2526;--ink:#e8efec;--mut:#92a5a0;--line:#2a3a3b;--acc:#e0b64a;--acc2:#7fc4b4;--bad:#ff7d70;--ok:#6fd1a0}}
*{box-sizing:border-box}html,body{margin:0;background:var(--bg);color:var(--ink);font-family:system-ui,-apple-system,"Segoe UI",Tahoma,sans-serif;font-size:15px}
button,input,select{font:inherit;color:inherit}
.hide{display:none!important}
#login{min-height:100vh;display:flex;align-items:center;justify-content:center;padding:20px}
.box{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:24px;width:100%;max-width:380px}
.box h1{margin:0 0 4px;font-size:20px}.box p{margin:0 0 16px;color:var(--mut);font-size:13px}
label{display:block;font-size:13px;color:var(--mut);margin:10px 0 4px}
input,select{width:100%;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:transparent}
.btn{padding:10px 16px;border:0;border-radius:10px;background:var(--acc);color:#1d1d1d;font-weight:700;cursor:pointer}
.btn.sec{background:transparent;border:1px solid var(--line);color:var(--ink);font-weight:500}
.btn.sm{padding:6px 10px;font-size:13px}.btn[disabled]{opacity:.5}
.err{color:var(--bad);font-size:13px;min-height:18px;margin-top:8px}
#app{display:flex;min-height:100vh}
nav{width:220px;flex:none;background:var(--acc2);color:#fff;padding:14px 10px;position:sticky;top:0;height:100vh;overflow:auto}
nav h2{font-size:15px;margin:4px 8px 14px;color:#fff}
nav a{display:block;padding:10px 12px;border-radius:10px;color:#dfeae6;text-decoration:none;margin-bottom:3px;font-size:14px;cursor:pointer}
nav a.on{background:rgba(255,255,255,.16);color:#fff;font-weight:700}
nav a.soon{opacity:.55}nav a small{display:block;font-size:11px;opacity:.8}
main{flex:1;min-width:0;padding:16px 18px 40px}
.top{display:flex;gap:10px;align-items:center;justify-content:space-between;margin-bottom:12px;flex-wrap:wrap}
.top h1{margin:0;font-size:20px}
.menu{display:none}
.bar{display:flex;gap:6px;flex-wrap:wrap;align-items:center;margin-bottom:14px}
.chip{padding:6px 12px;border:1px solid var(--line);border-radius:999px;background:var(--card);cursor:pointer;font-size:13px}
.chip.on{background:var(--acc);border-color:var(--acc);color:#1d1d1d;font-weight:700}
.bar input[type=date]{width:auto;padding:6px 8px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(170px,1fr));gap:10px;margin-bottom:14px}
.card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:12px 14px}
.stat b{display:block;font-size:22px;margin-top:4px}.stat span{color:var(--mut);font-size:12.5px}.stat small{display:block;color:var(--mut);font-size:11px;margin-top:3px}
.cols{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:12px;margin-bottom:14px}
.card h3{margin:0 0 10px;font-size:15px}
.note{background:rgba(199,154,44,.14);border:1px solid var(--acc);border-radius:10px;padding:8px 12px;font-size:13px;margin-bottom:12px}
.warn{background:rgba(179,57,47,.1);border-color:var(--bad)}
.tw{overflow-x:auto}
table{border-collapse:collapse;width:100%;font-size:13.5px}
th,td{padding:8px 10px;border-bottom:1px solid var(--line);text-align:right;white-space:nowrap}
th{color:var(--mut);font-weight:600;font-size:12.5px}
tr.click{cursor:pointer}tr.click:hover{background:rgba(199,154,44,.1)}
.num{font-variant-numeric:tabular-nums}
.pill{padding:2px 8px;border-radius:999px;font-size:12px}.pill.ok{background:rgba(46,125,91,.15);color:var(--ok)}.pill.bad{background:rgba(179,57,47,.15);color:var(--bad)}
.hb{display:flex;align-items:center;gap:8px;margin:6px 0;font-size:13px}
.hb .l{width:110px;flex:none;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.hb .t{flex:1;background:var(--line);border-radius:6px;height:16px;overflow:hidden}.hb .t i{display:block;height:100%;border-radius:6px}
.hb .v{width:92px;flex:none;text-align:left;color:var(--mut);direction:ltr}
.legend{display:flex;flex-wrap:wrap;gap:6px 12px;font-size:12.5px;margin-top:8px}.legend i{display:inline-block;width:10px;height:10px;border-radius:3px;margin-left:5px}
.empty{color:var(--mut);padding:18px;text-align:center}
svg text{fill:var(--mut);font-size:10px}
.pager{display:flex;gap:8px;align-items:center;justify-content:center;margin-top:10px}
@media (max-width:820px){nav{position:fixed;inset:0 0 0 auto;z-index:20;transform:translateX(100%);transition:.2s;width:78%;max-width:280px}nav.open{transform:none}.menu{display:inline-block}}
</style>
</head>
<body>
<section id="login">
  <div class="box">
    <h1>All Ling One Admin</h1>
    <p>ورود مدیر. فقط ایمیل‌های مجاز می‌توانند وارد شوند.</p>
    <label for="em">ایمیل</label><input id="em" type="email" autocomplete="username" dir="ltr">
    <label for="pw">رمز عبور</label><input id="pw" type="password" autocomplete="current-password" dir="ltr">
    <div style="margin-top:14px"><button class="btn" id="go" style="width:100%">ورود</button></div>
    <div class="err" id="lerr"></div>
  </div>
</section>

<div id="app" class="hide">
  <nav id="nav">
    <h2>All Ling One Admin</h2>
    <a data-v="dash">داشبورد</a>
    <a data-v="users" class="soon">کاربران<small>مرحله ۲</small></a>
    <a data-v="ai">هوش مصنوعی</a>
    <a data-v="pop">رتبه‌بندی محبوبیت</a>
    <a data-v="stories" class="soon">داستان‌ها و محتوای اشتراکی<small>مرحله ۳</small></a>
    <a data-v="words" class="soon">لغات و مکالمات<small>مرحله ۳</small></a>
    <a data-v="pay" class="soon">پرداخت‌ها و اشتراک‌ها<small>مرحله ۲</small></a>
    <a data-v="fin" class="soon">گزارش‌های مالی<small>مرحله ۴</small></a>
    <div style="margin-top:16px;padding:0 8px;font-size:12px;opacity:.85" id="who"></div>
    <a id="out" style="margin-top:8px">خروج</a>
  </nav>
  <main>
    <div class="top"><div><button class="btn sec sm menu" id="mb">☰ منو</button> <h1 id="title" style="display:inline"></h1></div></div>
    <div class="bar" id="rbar"></div>
    <div id="view"></div>
  </main>
</div>

<script nonce="__NONCE__">
(function(){
"use strict";
var NAMES={tab_conversations:"مکالمات",tab_story:"داستان",tab_grammar:"گرامر",tab_speaking:"تمرین گفتاری",tab_community:"اشتراک‌گذاری‌ها",tab_words:"لغات",tab_vocab_in_use:"لغات در کاربرد",tab_slang:"اسلنگ",tab_favorites:"علاقه‌مندی‌ها",tab_review:"مرور",
example:"مثال‌ساز AI",grammar:"گرامر AI",story:"داستان‌ساز AI",chat:"چت AI",videocall:"ویدیوکال AI",live:"ترجمه‌ی زنده",magnifier:"ذره‌بین",ytsub:"ترجمه‌ی یوتیوب","import":"ایمپورت",translate:"ترجمه‌ی متن",other:"سایر AI"};
var OPS={open:"باز شدن",start:"شروع",ai:"درخواست AI"};
var COLORS=["var(--c1)","var(--c2)","var(--c3)","var(--c4)","var(--c5)","var(--c6)","var(--c7)","var(--c8)"];
var $=function(s){return document.querySelector(s)};
var nf=new Intl.NumberFormat("fa-IR");
function n(x){return nf.format(Math.round(Number(x)||0))}
function esc(s){return String(s==null?"":s).replace(/[&<>"']/g,function(c){return{"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]})}
function fname(f){return NAMES[f]||f}
function usd(micro){var v=(Number(micro)||0)/1e6;return "$"+(v>=1?v.toFixed(2):v.toFixed(4))}
function dstr(d){return d.toISOString().slice(0,10)}
function shift(n){var d=new Date();d.setUTCDate(d.getUTCDate()+n);return dstr(d)}
function fdate(ms){return ms?new Date(Number(ms)).toLocaleDateString("fa-IR"):"—"}
function ftime(ms){return new Date(Number(ms)).toLocaleString("fa-IR")}

var R={from:shift(-6),to:shift(0),preset:"7"};
var cur="dash",busy=0,popKind="all",aiF={feature:"",provider:"",ok:"",q:"",page:1};

function api(path,params){
  var u="/admin/api/"+path;
  var qs=[];for(var k in (params||{})){if(params[k]!==""&&params[k]!=null)qs.push(encodeURIComponent(k)+"="+encodeURIComponent(params[k]))}
  if(qs.length)u+="?"+qs.join("&");
  return fetch(u,{headers:{"X-Admin-Req":"1"},credentials:"same-origin"}).then(function(r){
    if(r.status===401){showLogin();throw new Error("401")}
    if(!r.ok)throw new Error("HTTP "+r.status);
    return r.json();
  });
}

// ── charts (SVG/CSS، بدون کتابخانه‌ی بیرونی)
function hbars(items,fmt){
  if(!items.length)return '<div class="empty">داده‌ای نیست</div>';
  var mx=Math.max.apply(null,items.map(function(i){return i.v}))||1;
  return items.map(function(i,ix){return '<div class="hb"><div class="l" title="'+esc(i.l)+'">'+esc(i.l)+'</div><div class="t"><i style="width:'+Math.max(2,i.v*100/mx)+'%;background:'+COLORS[ix%8]+'"></i></div><div class="v">'+esc(fmt?fmt(i):n(i.v))+'</div></div>'}).join("");
}
function pie(items){
  var tot=items.reduce(function(s,i){return s+i.v},0);
  if(!tot)return '<div class="empty">داده‌ای نیست</div>';
  var a=-Math.PI/2,out='<svg viewBox="-1 -1 2 2" width="190" height="190" style="display:block;margin:auto">';
  items.forEach(function(i,ix){
    var f=i.v/tot;if(f<=0)return;
    if(f>=0.9999){out+='<circle r="1" fill="'+COLORS[ix%8]+'"></circle>';return}
    var b=a+f*2*Math.PI,x1=Math.cos(a),y1=Math.sin(a),x2=Math.cos(b),y2=Math.sin(b);
    out+='<path d="M0 0L'+x1+' '+y1+'A1 1 0 '+(f>0.5?1:0)+' 1 '+x2+' '+y2+'Z" fill="'+COLORS[ix%8]+'"></path>';a=b;
  });
  out+='</svg><div class="legend">'+items.map(function(i,ix){return '<span><i style="background:'+COLORS[ix%8]+'"></i>'+esc(i.l)+' ('+(i.v*100/tot).toFixed(1)+'٪)</span>'}).join("")+'</div>';
  return out;
}
function line(series,names){
  // series: [{label,color,pts:[{x:'YYYY-MM-DD',y:number}]}] — محورِ x مشترک
  var days={};series.forEach(function(s){s.pts.forEach(function(p){days[p.x]=1})});
  var xs=Object.keys(days).sort();if(!xs.length)return '<div class="empty">داده‌ای نیست</div>';
  var W=420,H=170,pl=34,pb=18,pt=8,pr=8,mx=1;
  series.forEach(function(s){s.pts.forEach(function(p){if(p.y>mx)mx=p.y})});
  function X(i){return pl+(xs.length===1?(W-pl-pr)/2:i*(W-pl-pr)/(xs.length-1))}
  function Y(v){return pt+(H-pt-pb)*(1-v/mx)}
  var o='<svg viewBox="0 0 '+W+' '+H+'" width="100%" style="direction:ltr">';
  for(var g=0;g<=3;g++){var v=mx*g/3,y=Y(v);o+='<line x1="'+pl+'" x2="'+(W-pr)+'" y1="'+y+'" y2="'+y+'" stroke="var(--line)"/><text x="'+(pl-4)+'" y="'+(y+3)+'" text-anchor="end">'+Math.round(v)+'</text>'}
  var step=Math.ceil(xs.length/6);
  xs.forEach(function(d,i){if(i%step===0||i===xs.length-1)o+='<text x="'+X(i)+'" y="'+(H-4)+'" text-anchor="middle">'+d.slice(5)+'</text>'});
  series.forEach(function(s){
    var m={};s.pts.forEach(function(p){m[p.x]=p.y});
    var pts=xs.map(function(d,i){return X(i)+","+Y(m[d]||0)}).join(" ");
    o+='<polyline fill="none" stroke="'+s.color+'" stroke-width="2" points="'+pts+'"/>';
    xs.forEach(function(d,i){o+='<circle cx="'+X(i)+'" cy="'+Y(m[d]||0)+'" r="2.5" fill="'+s.color+'"/>'});
  });
  o+='</svg><div class="legend">'+series.map(function(s){return '<span><i style="background:'+s.color+'"></i>'+esc(s.label)+'</span>'}).join("")+'</div>';
  return o;
}
function stat(label,val,sub){return '<div class="card stat"><span>'+esc(label)+'</span><b>'+val+'</b>'+(sub?'<small>'+sub+'</small>':'')+'</div>'}

// ── date bar
function renderBar(){
  var p=[["0","امروز"],["7","۷ روز اخیر"],["30","۳۰ روز اخیر"],["c","بازه‌ی دلخواه"]];
  $("#rbar").innerHTML=p.map(function(x){return '<span class="chip'+(R.preset===x[0]?" on":"")+'" data-p="'+x[0]+'">'+x[1]+'</span>'}).join("")+
   (R.preset==="c"?' <input type="date" id="df" value="'+R.from+'"> تا <input type="date" id="dt" value="'+R.to+'"> <button class="btn sm" id="dgo">اعمال</button>':'');
}
$("#rbar").addEventListener("click",function(e){
  var t=e.target;
  if(t.dataset&&t.dataset.p){
    var p=t.dataset.p;R.preset=p;
    if(p==="0"){R.from=shift(0);R.to=shift(0)}else if(p==="7"){R.from=shift(-6);R.to=shift(0)}else if(p==="30"){R.from=shift(-29);R.to=shift(0)}
    renderBar();if(p!=="c")load();
  }
  if(t.id==="dgo"){var f=$("#df").value,to=$("#dt").value;if(f&&to){R.from=f;R.to=to;load()}}
});

// ── views
function note(r){return ''}
function dash(d){
  var u=d.users,a=d.active,ai=d.ai||{},rv=d.revenue;
  var h='';
  if(!u.available)h+='<div class="note warn">آمار کاربران در دسترس نیست: '+esc(u.reason||"")+'</div>';
  h+='<div class="note">آمار «کاربران فعال» و «استفاده از امکانات» از تاریخ شروعِ ثبتِ رویدادها ('+(a.since?esc(new Date(a.since).toLocaleDateString("fa-IR")):"هنوز شروع نشده")+') موجود است؛ قبل از آن داده‌ای وجود ندارد. آمارِ AI از '+(ai.since?esc(fdate(ai.since)):"—")+'.</div>';
  h+='<div class="grid">';
  h+=stat("کل کاربران",u.available?n(u.total):"—","از Supabase");
  h+=stat("کاربران جدید (بازه)",u.available?n(u.new_in_range):"—");
  h+=stat("ورود در بازه",u.available?n(u.signed_in_range):"—","آخرین ورود در بازه");
  h+=stat("فعال امروز",n(a.today),"بر پایه‌ی رویدادها");
  h+=stat("فعال ۷ روز",n(a.d7));
  h+=stat("فعال ۳۰ روز",n(a.d30));
  h+=stat("فعال در بازه",n(a.in_range),n(a.uses_in_range)+" استفاده");
  h+=stat("اشتراک Pro فعال",n(d.subscriptions.pro_active),"شامل اعطای دستی");
  var pc=0;(rv.purchases||[]).forEach(function(p){pc+=p.n});
  h+=stat("خرید اشتراک (بازه)",n(pc),"تأییدشده در مارکت‌ها");
  h+=stat("درآمد تخمینی",rv.configured?(rv.total==null?"—":n(rv.total)+" "+esc(rv.currency||"")):"—",rv.configured?(rv.unpriced&&rv.unpriced.length?"قیمتِ تنظیم‌نشده: "+esc(rv.unpriced.join("، ")):"تعداد × قیمتِ تنظیم‌شده"):"قیمت‌ها (SKU_PRICES) تنظیم نشده");
  h+=stat("درخواست AI",n(ai.requests),n(ai.failed)+" ناموفق");
  h+=stat("هزینه‌ی AI (تخمینی)",usd(ai.cost_micro),n(ai.cached)+" از کش");
  h+='</div><div class="cols">';
  h+='<div class="card"><h3>کاربران فعال و استفاده در هر روز</h3>'+line([{label:"کاربران فعال",color:"var(--c2)",pts:a.series.map(function(r){return{x:r.day,y:r.users}})},{label:"تعداد استفاده",color:"var(--c1)",pts:a.series.map(function(r){return{x:r.day,y:r.uses}})}])+'</div>';
  h+='<div class="card"><h3>پرکاربردترین امکانات</h3>'+hbars(d.top_features.map(function(r){return{l:fname(r.feature),v:r.uses,u:r.users}}),function(i){return n(i.v)+" / "+n(i.u)+" نفر"})+'</div>';
  h+='<div class="card"><h3>درخواست و هزینه‌ی AI در هر روز</h3>'+line([{label:"درخواست",color:"var(--c3)",pts:(ai.series||[]).map(function(r){return{x:r.day,y:r.requests}})},{label:"ناموفق",color:"var(--bad)",pts:(ai.series||[]).map(function(r){return{x:r.day,y:r.failed}})}])+'</div>';
  h+='</div>';
  return h;
}

function aiView(d){
  var t=d.totals||{requests:0};
  var h='<div class="note">'+(d.since?'ثبتِ ریزِ درخواست‌های AI از '+esc(fdate(d.since))+' شروع شده؛ قبل از آن فقط تجمیعِ روزانه وجود دارد که با این آمار ترکیب نمی‌شود.':'هنوز درخواستِ AI ثبت نشده است.')+' توکن و هزینه تخمینی‌اند (تعرفه‌ی AI_PRICING).</div>';
  h+='<div class="bar"><select id="f_feature" style="width:auto"><option value="">همه‌ی قابلیت‌ها</option>'+["example","grammar","story","chat","videocall","live","magnifier","ytsub","import","translate","other"].map(function(f){return '<option value="'+f+'"'+(aiF.feature===f?" selected":"")+'>'+esc(fname(f))+'</option>'}).join("")+'</select>'+
   '<select id="f_ok" style="width:auto"><option value="">موفق و ناموفق</option><option value="1"'+(aiF.ok==="1"?" selected":"")+'>فقط موفق</option><option value="0"'+(aiF.ok==="0"?" selected":"")+'>فقط ناموفق</option></select>'+
   '<input id="f_q" placeholder="ایمیل یا شناسه‌ی کاربر" value="'+esc(aiF.q)+'" style="width:200px" dir="ltr"><button class="btn sm" id="f_go">فیلتر</button><button class="btn sec sm" id="f_csv">خروجی CSV</button></div>';
  h+='<div class="grid">'+stat("درخواست‌ها",n(t.requests))+stat("ناموفق",n(t.failed))+stat("از کش",n(t.cached))+stat("توکن ورودی",n(t.in_tok))+stat("توکن خروجی",n(t.out_tok))+stat("هزینه‌ی تخمینی",usd(t.cost_micro))+stat("میانگین زمان پاسخ",t.avg_ms?n(t.avg_ms)+" ms":"—")+'</div>';
  h+='<div class="cols"><div class="card"><h3>سهم قابلیت‌ها (درخواست)</h3>'+pie(d.by_feature.map(function(r){return{l:fname(r.feature),v:r.requests}}))+'</div>';
  h+='<div class="card"><h3>هزینه به تفکیک قابلیت</h3>'+hbars(d.by_feature.map(function(r){return{l:fname(r.feature),v:r.cost_micro}}).sort(function(a,b){return b.v-a.v}),function(i){return usd(i.v)})+'</div>';
  h+='<div class="card"><h3>در هر روز</h3>'+line([{label:"درخواست",color:"var(--c3)",pts:d.by_day.map(function(r){return{x:r.day,y:r.requests}})},{label:"ناموفق",color:"var(--bad)",pts:d.by_day.map(function(r){return{x:r.day,y:r.failed}})}])+'</div></div>';
  h+='<div class="card tw" style="margin-bottom:12px"><h3>به تفکیک قابلیت</h3><table><tr><th>قابلیت</th><th>درخواست</th><th>ناموفق</th><th>از کش</th><th>توکن ورودی</th><th>توکن خروجی</th><th>هزینه</th><th>میانگین زمان</th></tr>'+
    (d.by_feature.map(function(r){return '<tr><td>'+esc(fname(r.feature))+'</td><td class="num">'+n(r.requests)+'</td><td class="num">'+n(r.failed)+'</td><td class="num">'+n(r.cached)+'</td><td class="num">'+n(r.in_tok)+'</td><td class="num">'+n(r.out_tok)+'</td><td class="num">'+usd(r.cost_micro)+'</td><td class="num">'+(r.avg_ms?n(r.avg_ms)+" ms":"—")+'</td></tr>'}).join("")||'<tr><td colspan="8" class="empty">داده‌ای نیست</td></tr>')+'</table></div>';
  h+='<div class="card tw" style="margin-bottom:12px"><h3>به تفکیک ارائه‌دهنده و مدل</h3><table><tr><th>ارائه‌دهنده</th><th>مدل</th><th>درخواست</th><th>ناموفق</th><th>توکن ورودی</th><th>توکن خروجی</th><th>هزینه</th></tr>'+
    (d.by_model.map(function(r){return '<tr><td>'+esc(r.provider)+'</td><td dir="ltr">'+esc(r.model||"—")+'</td><td class="num">'+n(r.requests)+'</td><td class="num">'+n(r.failed)+'</td><td class="num">'+n(r.in_tok)+'</td><td class="num">'+n(r.out_tok)+'</td><td class="num">'+usd(r.cost_micro)+'</td></tr>'}).join("")||'<tr><td colspan="7" class="empty">داده‌ای نیست</td></tr>')+'</table></div>';
  h+='<div class="card tw" style="margin-bottom:12px"><h3>پرهزینه‌ترین کاربران</h3><table><tr><th>کاربر</th><th>درخواست</th><th>هزینه</th></tr>'+
    (d.top_users.map(function(r){return '<tr><td dir="ltr">'+esc(r.email||r.user_id)+'</td><td class="num">'+n(r.requests)+'</td><td class="num">'+usd(r.cost_micro)+'</td></tr>'}).join("")||'<tr><td colspan="3" class="empty">داده‌ای نیست</td></tr>')+'</table></div>';
  h+='<div class="card tw"><h3>درخواست‌های اخیر</h3><table><tr><th>زمان</th><th>کاربر</th><th>قابلیت</th><th>ارائه‌دهنده</th><th>مدل</th><th>کش</th><th>نتیجه</th><th>توکن (ورودی/خروجی)</th><th>هزینه</th><th>زمان پاسخ</th></tr>'+
    (d.recent.map(function(r){return '<tr><td>'+esc(ftime(r.ts))+'</td><td dir="ltr">'+esc(r.email||String(r.user_id).slice(0,8))+'</td><td>'+esc(fname(r.feature))+'</td><td>'+esc(r.provider)+'</td><td dir="ltr">'+esc(r.model||"—")+'</td><td>'+(r.cached?"بله":"—")+'</td><td><span class="pill '+(r.ok?"ok":"bad")+'">'+(r.ok?"موفق":"ناموفق")+'</span></td><td class="num">'+n(r.in_tok)+" / "+n(r.out_tok)+'</td><td class="num">'+usd(r.cost_micro)+'</td><td class="num">'+(r.ms?n(r.ms)+" ms":"—")+'</td></tr>'}).join("")||'<tr><td colspan="10" class="empty">داده‌ای نیست</td></tr>')+'</table>'+
    '<div class="pager"><button class="btn sec sm" id="pg_prev"'+(d.page<=1?" disabled":"")+'>قبلی</button><span>صفحه '+n(d.page)+'</span><button class="btn sec sm" id="pg_next"'+(d.recent.length<d.page_size?" disabled":"")+'>بعدی</button></div></div>';
  return h;
}

function popView(d){
  var h='<div class="note">'+(d.since?'ثبتِ رویدادها از '+esc(new Date(d.since).toLocaleDateString("fa-IR"))+' شروع شده؛ آمارِ قبل از آن وجود ندارد و ترکیب نمی‌شود.':'ثبتِ رویدادها هنوز شروع نشده.')+' درصد = سهمِ استفاده‌ی هر بخش از مجموعِ استفاده‌ی همه‌ی بخش‌ها (در فیلترِ انتخابی).</div>';
  h+='<div class="bar">'+[["all","همه"],["tabs","تب‌ها"],["ai","قابلیت‌های AI و ابزارها"]].map(function(x){return '<span class="chip'+(popKind===x[0]?" on":"")+'" data-k="'+x[0]+'">'+x[1]+'</span>'}).join("")+'</div>';
  h+='<div class="grid">'+stat("مجموع استفاده",n(d.total_uses))+stat("کاربران یکتا",n(d.total_users))+stat("تعداد بخش‌ها",n(d.ranking.length))+'</div>';
  h+='<div class="cols"><div class="card"><h3>نمودار میله‌ای (تعداد استفاده)</h3>'+hbars(d.ranking.slice(0,12).map(function(r){return{l:fname(r.feature),v:r.uses}}))+'</div>';
  h+='<div class="card"><h3>نمودار دایره‌ای (سهم)</h3>'+pie(topPlusOther(d.ranking))+'</div></div>';
  h+='<div class="card tw"><h3>رتبه‌بندی (برای جزئیات روی ردیف بزنید)</h3><table><tr><th>رتبه</th><th>امکان</th><th>تعداد استفاده</th><th>کاربران یکتا</th><th>درصد</th><th>موفق</th></tr>'+
   (d.ranking.map(function(r){return '<tr class="click" data-f="'+esc(r.feature)+'"><td class="num">'+n(r.rank)+'</td><td>'+esc(fname(r.feature))+'</td><td class="num">'+n(r.uses)+'</td><td class="num">'+n(r.users)+'</td><td class="num">'+r.pct.toFixed(1)+'٪</td><td class="num">'+(r.uses?(r.ok_uses*100/r.uses).toFixed(0):0)+'٪</td></tr>'}).join("")||'<tr><td colspan="6" class="empty">در این بازه داده‌ای ثبت نشده</td></tr>')+'</table></div><div id="pdet"></div>';
  return h;
}
function topPlusOther(rk){
  var a=rk.slice(0,7).map(function(r){return{l:fname(r.feature),v:r.uses}});
  var rest=rk.slice(7).reduce(function(s,r){return s+r.uses},0);
  if(rest)a.push({l:"سایر",v:rest});return a;
}
function popDetail(d){
  var h='<div class="card" style="margin-top:12px"><h3>جزئیات: '+esc(fname(d.feature))+'</h3><div class="cols">';
  h+='<div>'+line([{label:"تعداد استفاده",color:"var(--c1)",pts:d.by_day.map(function(r){return{x:r.day,y:r.uses}})},{label:"کاربران یکتا",color:"var(--c2)",pts:d.by_day.map(function(r){return{x:r.day,y:r.users}})}])+'</div>';
  h+='<div class="tw"><table><tr><th>نوع عملیات</th><th>منبع</th><th>تعداد</th><th>موفق</th></tr>'+(d.ops.map(function(o){return '<tr><td>'+esc(OPS[o.op]||o.op)+'</td><td>'+(o.src==="app"?"اپ":"سرور")+'</td><td class="num">'+n(o.n)+'</td><td class="num">'+n(o.ok_n)+'</td></tr>'}).join("")||'<tr><td colspan="4" class="empty">—</td></tr>')+'</table>';
  h+='<table style="margin-top:10px"><tr><th>پرکاربرترین کاربران</th><th>استفاده</th></tr>'+(d.top_users.map(function(u){return '<tr><td dir="ltr">'+esc(u.email||String(u.user_id).slice(0,8))+'</td><td class="num">'+n(u.uses)+'</td></tr>'}).join("")||'<tr><td colspan="2" class="empty">—</td></tr>')+'</table></div>';
  return h+'</div></div>';
}
var TITLES={dash:"داشبورد",ai:"گزارش مصرف هوش مصنوعی",pop:"رتبه‌بندی محبوبیت امکانات"};
var SOON={users:["کاربران","مرحله ۲: لیست و جزئیات کاربران از Supabase Admin API، وضعیت اشتراک و فعالیت."],stories:["داستان‌ها و محتوای اشتراکی","مرحله ۳"],words:["لغات و مکالمات","مرحله ۳: فقط‌خواندنی با جست‌وجو و جزئیات."],pay:["پرداخت‌ها و اشتراک‌ها","مرحله ۲: تراکنش‌ها، اشتراک‌ها و اعتبارها."],fin:["گزارش‌های مالی","مرحله ۴"]};

function setView(v){
  cur=v;
  document.querySelectorAll("nav a[data-v]").forEach(function(a){a.classList.toggle("on",a.dataset.v===v)});
  $("#nav").classList.remove("open");
  location.hash=v;
  $("#title").textContent=(TITLES[v]||(SOON[v]&&SOON[v][0])||"");
  if(SOON[v]){$("#rbar").innerHTML="";$("#view").innerHTML='<div class="card empty">'+esc(SOON[v][1])+'<br>این بخش در مرحله‌ی بعدی ساخته می‌شود و فعلاً داده‌ی نمایشی ندارد.</div>';return}
  renderBar();load();
}
function load(){
  var my=++busy;
  $("#view").innerHTML='<div class="empty">در حال بارگذاری…</div>';
  var p;
  if(cur==="dash")p=api("overview",{from:R.from,to:R.to}).then(dash);
  else if(cur==="ai")p=api("ai",{from:R.from,to:R.to,feature:aiF.feature,provider:aiF.provider,ok:aiF.ok,q:aiF.q,page:aiF.page}).then(aiView);
  else p=api("popularity",{from:R.from,to:R.to,kind:popKind}).then(popView);
  p.then(function(h){if(my===busy)$("#view").innerHTML=h}).catch(function(e){if(String(e.message)!=="401"&&my===busy)$("#view").innerHTML='<div class="note warn">خطا در دریافت اطلاعات ('+esc(e.message)+')</div>'});
}
$("#view").addEventListener("click",function(e){
  var t=e.target;
  if(t.dataset&&t.dataset.k){popKind=t.dataset.k;load();return}
  var tr=t.closest&&t.closest("tr[data-f]");
  if(tr){api("popularity/detail",{feature:tr.dataset.f,from:R.from,to:R.to}).then(function(d){$("#pdet").innerHTML=popDetail(d);$("#pdet").scrollIntoView({behavior:"smooth"})});return}
  if(t.id==="f_go"){aiF.feature=$("#f_feature").value;aiF.ok=$("#f_ok").value;aiF.q=$("#f_q").value;aiF.page=1;load()}
  if(t.id==="pg_prev"){aiF.page=Math.max(1,aiF.page-1);load()}
  if(t.id==="pg_next"){aiF.page++;load()}
  if(t.id==="f_csv"){var qs="from="+R.from+"&to="+R.to+"&format=csv&feature="+encodeURIComponent($("#f_feature").value)+"&ok="+$("#f_ok").value+"&q="+encodeURIComponent($("#f_q").value);
    fetch("/admin/api/ai?"+qs,{headers:{"X-Admin-Req":"1"},credentials:"same-origin"}).then(function(r){return r.blob()}).then(function(b){var a=document.createElement("a");a.href=URL.createObjectURL(b);a.download="ai-"+R.from+"_"+R.to+".csv";a.click();setTimeout(function(){URL.revokeObjectURL(a.href)},3000)})}
});
$("#nav").addEventListener("click",function(e){var a=e.target.closest("a[data-v]");if(a)setView(a.dataset.v)});
$("#mb").addEventListener("click",function(){$("#nav").classList.toggle("open")});
$("#out").addEventListener("click",function(){fetch("/admin/api/logout",{method:"POST",headers:{"X-Admin-Req":"1"},credentials:"same-origin"}).then(showLogin)});

function showLogin(){$("#app").classList.add("hide");$("#login").classList.remove("hide");$("#pw").value=""}
function showApp(me){
  $("#login").classList.add("hide");$("#app").classList.remove("hide");$("#who").textContent=me.email;
  var v=(location.hash||"").slice(1);setView(TITLES[v]||SOON[v]?v:"dash");
}
function doLogin(){
  var b=$("#go");b.disabled=true;$("#lerr").textContent="";
  fetch("/admin/api/login",{method:"POST",headers:{"Content-Type":"application/json","X-Admin-Req":"1"},credentials:"same-origin",body:JSON.stringify({email:$("#em").value,password:$("#pw").value})})
  .then(function(r){return r.json().then(function(j){return[r.status,j]})})
  .then(function(x){b.disabled=false;
    if(x[0]===200){api("me").then(showApp)}
    else if(x[0]===429)$("#lerr").textContent="تلاش‌های ناموفق زیاد بود. ۱۵ دقیقه بعد دوباره امتحان کنید.";
    else if(x[0]===503)$("#lerr").textContent="سرور برای ورود تنظیم نشده یا Supabase در دسترس نیست.";
    else $("#lerr").textContent="ایمیل یا رمز عبور نادرست است.";})
  .catch(function(){b.disabled=false;$("#lerr").textContent="خطای شبکه"});
}
$("#go").addEventListener("click",doLogin);
$("#pw").addEventListener("keydown",function(e){if(e.key==="Enter")doLogin()});
api("me").then(showApp).catch(function(){showLogin()});
})();
</script>
</body>
</html>
`;
