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
/* مرحله ۳: فهرست‌ها در موبایل به‌صورت کارت */
@media (max-width:600px){.t3 table,.t3 tbody,.t3 tr,.t3 td{display:block}.t3 tr:first-child{display:none}
.t3 tr{border-bottom:1px solid var(--line);padding:8px 0}.t3 td{display:flex;justify-content:space-between;gap:10px;border:0;padding:2px 0;white-space:normal;overflow-wrap:anywhere}
.t3 td[data-l]::before{content:attr(data-l);color:var(--mut);flex:none}}
.xs{overflow-x:auto}
.wide{width:100%;max-width:520px}
.cfb{display:block;width:100%;height:14px;margin:10px 0 2px;border-radius:6px}.cfs{color:var(--mut);font-size:12.5px;margin:4px 0 6px}.cfm{margin-bottom:12px}
.ad{margin-bottom:12px}.ad h3 .pill{font-weight:500}.ad p{margin:6px 0;overflow-wrap:anywhere}.ad .mut{color:var(--mut);font-size:13px}.ad input[type=checkbox]{width:auto}.ad.wide{max-width:560px}.mk a.btn{display:inline-block;text-decoration:none}.mk p{overflow-wrap:anywhere}
.mk img{max-width:100%;max-height:220px;display:block;border-radius:8px;margin:6px 0}.mk textarea{width:100%;font:inherit;color:inherit;background:transparent;border:1px solid var(--line);border-radius:10px;padding:10px}
.adsep{margin-top:24px}
/* کادرهای رنگی: هر کادر رنگ خودش را دارد */
#view .card{--k:#0f766e;border:1px solid var(--line);border-top:4px solid var(--k);box-shadow:0 2px 8px rgba(0,0,0,.07)}
#view .card:nth-of-type(6n+2){--k:#2563eb}#view .card:nth-of-type(6n+3){--k:#7c3aed}#view .card:nth-of-type(6n+4){--k:#be185d}#view .card:nth-of-type(6n+5){--k:#c2410c}#view .card:nth-of-type(6n){--k:#15803d}
#view .card h3{margin:-12px -14px 12px;padding:10px 14px;background:var(--k);color:#fff;border-radius:10px 10px 0 0}
#view .card h3 .pill{background:#fff;color:#1d2b28}
#view .card th{color:var(--ink);background:rgba(127,127,127,.12);border-bottom:2px solid var(--k)}
#view .card tr:nth-child(odd) td{background:rgba(127,127,127,.06)}
#view .stat{background-image:linear-gradient(var(--k),var(--k));background-repeat:no-repeat;background-size:6px 100%;background-position:right}
#view .stat b{color:var(--k)}
@media (prefers-color-scheme:dark){#view .stat b{color:var(--ink)}}
.pos{color:var(--ok);font-weight:700}.neg{color:var(--bad);font-weight:700}
/* کادر نرخ دلار */
.fx{background:linear-gradient(135deg,#1f4a43,#2563eb);color:#fff;border-radius:14px;padding:12px 14px;margin-bottom:14px;display:flex;flex-wrap:wrap;gap:10px 24px;box-shadow:0 3px 12px rgba(0,0,0,.18)}
.fx div{display:flex;flex-wrap:wrap;align-items:center;gap:8px}
.fx label{color:#fff;margin:0;font-weight:700}
.fx input{width:9em;background:#fff;color:#1d2b28;border:0;direction:ltr;text-align:center;font-weight:700}
.fx output{font-weight:700;font-size:16px}
.fx small{flex-basis:100%;opacity:.9}
.tm{display:inline-block;margin-inline-start:6px;padding:0 7px;border-radius:999px;background:rgba(199,154,44,.22);border:1px solid var(--acc);color:var(--ink);font-size:12px;font-weight:700;direction:rtl;white-space:nowrap}
.tm:empty{display:none}
td .tm{display:block;width:max-content;margin:3px 0 0}
#view>.card{margin-bottom:12px}
.hb .v{width:auto;min-width:92px}
.hb .t svg{display:block;width:100%;height:100%}
.legend svg{width:10px;height:10px;margin-left:5px}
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
    <a data-v="users">کاربران</a>
    <a data-v="ai">هوش مصنوعی</a>
    <a data-v="heavy">پرمصرف‌ها</a>
    <a data-v="subman">مدیریت اشتراک</a>
    <a data-v="promo">تبلیغات</a>
    <a data-v="limits">سقف‌های مصرف</a>
    <a data-v="supa">مصرف Supabase</a>
    <a data-v="cf">مصرف Cloudflare</a>
    <a data-v="img">تصویرسازهای AI</a>
    <a data-v="mk_bazaar" class="mk-nav hide">بازار</a>
    <a data-v="mk_myket" class="mk-nav hide">مایکت</a>
    <a data-v="mk_play" class="mk-nav hide">Google Play</a>
    <a data-v="aisec">سرویس هر بخش</a>
    <a data-v="aicfg">مدل‌ها و زنجیره‌ها</a>
    <a data-v="pop">رتبه‌بندی محبوبیت</a>
    <a data-v="pay">پرداخت‌ها و اشتراک‌ها</a>
    <a data-v="stories">داستان‌ها</a>
    <a data-v="shared">محتوای اشتراکی</a>
    <a data-v="words">آمار لغات</a>
    <a data-v="convs">آمار مکالمات</a>
    <a data-v="fin">گزارش‌های مالی</a>
    <div style="margin-top:16px;padding:0 8px;font-size:12px;opacity:.85" id="who"></div>
    <a id="out" style="margin-top:8px">خروج</a>
  </nav>
  <main>
    <div class="top"><div><button class="btn sec sm menu" id="mb">☰ منو</button> <h1 id="title" style="display:inline"></h1></div></div>
    <div class="fx hide" id="fx">
      <div><label for="fx_rate">💵 نرخ دلار (تومان)</label><input id="fx_rate" inputmode="numeric" placeholder="مثلاً 288700"><button class="btn sm" id="fx_save">ذخیره</button></div>
      <div><label for="fx_usd">تبدیل مبلغ ($)</label><input id="fx_usd" inputmode="decimal" placeholder="0.05"><output id="fx_out">—</output></div>
      <small id="fx_msg">با نوشتن نرخ، مبلغ‌های دلاری پنل به تومان هم نشان داده می‌شوند.</small>
    </div>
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
var cur="dash",busy=0,popKind="all",aiF={feature:"",provider:"",ok:"",q:"",page:1},heavyMode="all";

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
  return items.map(function(i,ix){return '<div class="hb"><div class="l" title="'+esc(i.l)+'">'+esc(i.l)+'</div><div class="t"><svg viewBox="0 0 100 10" preserveAspectRatio="none"><rect x="'+(100-Math.max(2,i.v*100/mx))+'" width="'+Math.max(2,i.v*100/mx)+'" height="10" fill="'+COLORS[ix%8]+'"/></svg></div><div class="v">'+esc(fmt?fmt(i):n(i.v))+'</div></div>'}).join("");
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
  out+='</svg><div class="legend">'+items.map(function(i,ix){return '<span><svg viewBox="0 0 1 1"><rect width="1" height="1" fill="'+COLORS[ix%8]+'"/></svg>'+esc(i.l)+' ('+(i.v*100/tot).toFixed(1)+'٪)</span>'}).join("")+'</div>';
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
  o+='</svg><div class="legend">'+series.map(function(s){return '<span><svg viewBox="0 0 1 1"><rect width="1" height="1" fill="'+s.color+'"/></svg>'+esc(s.label)+'</span>'}).join("")+'</div>';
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

// ☁️ Cloudflare داخلِ گزارشِ مصرفِ AI
function aiCfCard(c){
  if(!c)return '';
  var h='<div class="card tw"><h3>Cloudflare Workers AI (در همین بازه)</h3>';
  if(!c.available)return h+'<div class="note warn">این Secretها روی Worker تنظیم نیست: <bdi>'+esc((c.missing||[]).join(", "))+'</bdi></div></div>';
  h+='<p>درخواست‌های متنیِ موفق از زنجیره (cloudflareai): <b>'+n(c.chain_calls)+'</b></p>';
  if(c.err)return h+'<div class="note warn" dir="auto">آمار Cloudflare دریافت نشد: '+esc(c.err)+'<br>توکن باید دسترسی <bdi>Account Analytics: Read</bdi> داشته باشد.</div></div>';
  h+='<p>نورون مصرف‌شده در بازه: <b>'+n(c.neurons)+'</b> · سهمیه‌ی رایگان: '+n(c.daily_limit)+' در هر روز</p>';
  h+=tbl(["مدل","کاربرد","درخواست","نورون"],c.models.map(function(m){return '<tr><td dir="ltr">'+esc(m.model)+'</td><td>'+cfUse(m.model)+'</td><td class="num">'+(m.requests==null?"—":n(m.requests))+'</td><td class="num">'+n(m.neurons)+'</td></tr>'}),"در این بازه مصرفی در Cloudflare ثبت نشده");
  h+=tbl(["روز","نورون"],c.days.map(function(x){return '<tr><td dir="ltr">'+esc(x.day)+'</td><td class="num">'+n(x.neurons)+'</td></tr>'}));
  return h+'<p><small>این اعداد مستقیم از Cloudflare و مربوط به کل اکانت است؛ فیلترهای قابلیت، کاربر و نتیجه روی آن اثر ندارند و در جمع‌های بالای صفحه حساب نشده‌اند.</small></p></div>';
}
function cfUse(m){
  if(m.indexOf("flux")>=0)return "ساخت تصویر موضوع";
  if(m.indexOf("m2m100")>=0)return "ترجمه‌ی نام موضوع";
  if(m.indexOf("llama-3.3-70b")>=0)return "توصیف صحنه‌ی تصویر";
  if(m.indexOf("whisper")>=0)return "تبدیل صدا به متن";
  if(m.indexOf("gpt-oss")>=0)return "زنجیره‌ی متنی (cloudflareai)";
  return "—";
}

var PROV={cache:"از حافظه (رایگان)","n/a":"بدون سرویس متنی",all_failed:"همه ناموفق",groq:"گروک (Groq)",deepseek:"دیپ‌سیک",gemini:"جمینای گوگل",kilocode:"کیلوکد",ovhcloud:"او‌وی‌اچ",cerebras:"سربراس",cloudflareai:"هوش مصنوعی کلادفلر",mistral:"میسترال",openai:"اوپن‌ای‌آی",openrouter:"اوپن‌روتر",huggingface:"هاگینگ‌فیس",nvidianim:"انویدیا",ollamacloud:"اولاما"};
function pname(p){return PROV[p]?esc(p)+"<br><small>"+PROV[p]+"</small>":esc(p)}
function aiView(d){
  var t=d.totals||{requests:0};
  var h='<div class="note">'+(d.since?'ثبتِ ریزِ درخواست‌های AI از '+esc(fdate(d.since))+' شروع شده؛ قبل از آن فقط تجمیعِ روزانه وجود دارد که با این آمار ترکیب نمی‌شود.':'هنوز درخواستِ AI ثبت نشده است.')+' توکن و هزینه تخمینی‌اند (تعرفه‌ی AI_PRICING).</div>';
  h+='<div class="bar"><select id="f_feature" style="width:auto"><option value="">همه‌ی قابلیت‌ها</option>'+["example","grammar","story","chat","videocall","live","magnifier","ytsub","import","translate","other"].map(function(f){return '<option value="'+f+'"'+(aiF.feature===f?" selected":"")+'>'+esc(fname(f))+'</option>'}).join("")+'</select>'+
   '<select id="f_prov" style="width:auto"><option value="">همه‌ی سرویس‌ها</option>'+Object.keys(PROV).map(function(p){return '<option value="'+p+'"'+(aiF.provider===p?" selected":"")+'>'+esc(p)+'</option>'}).join("")+'</select>'+
   '<select id="f_ok" style="width:auto"><option value="">موفق و ناموفق</option><option value="1"'+(aiF.ok==="1"?" selected":"")+'>فقط موفق</option><option value="0"'+(aiF.ok==="0"?" selected":"")+'>فقط ناموفق</option></select>'+
   '<input id="f_q" placeholder="ایمیل یا شناسه‌ی کاربر" value="'+esc(aiF.q)+'" style="width:200px" dir="ltr"><button class="btn sm" id="f_go">فیلتر</button><button class="btn sec sm" id="f_csv">CSV ناموفق‌ها</button></div>';
  h+='<div class="grid">'+stat("درخواست‌ها",n(t.requests))+stat("ناموفق",n(t.failed))+stat("از کش",n(t.cached))+stat("توکن ورودی",n(t.in_tok))+stat("توکن خروجی",n(t.out_tok))+stat("هزینه‌ی تخمینی",usd(t.cost_micro))+stat("میانگین زمان پاسخ",t.avg_ms?n(t.avg_ms)+" ms":"—")+'</div>';
  h+='<div class="cols"><div class="card"><h3>سهم قابلیت‌ها (درخواست)</h3>'+pie(d.by_feature.map(function(r){return{l:fname(r.feature),v:r.requests}}))+'</div>';
  h+='<div class="card"><h3>هزینه به تفکیک قابلیت</h3>'+hbars(d.by_feature.map(function(r){return{l:fname(r.feature),v:r.cost_micro}}).sort(function(a,b){return b.v-a.v}),function(i){return usd(i.v)})+'</div>';
  h+='<div class="card"><h3>در هر روز</h3>'+line([{label:"درخواست",color:"var(--c3)",pts:d.by_day.map(function(r){return{x:r.day,y:r.requests}})},{label:"ناموفق",color:"var(--bad)",pts:d.by_day.map(function(r){return{x:r.day,y:r.failed}})}])+'</div></div>';
  h+='<div class="card tw" style="margin-bottom:12px"><h3>به تفکیک قابلیت</h3><table><tr><th>قابلیت</th><th>درخواست</th><th>ناموفق</th><th>از کش</th><th>توکن ورودی</th><th>توکن خروجی</th><th>هزینه</th><th>میانگین زمان</th></tr>'+
    (d.by_feature.map(function(r){return '<tr><td>'+esc(fname(r.feature))+'</td><td class="num">'+n(r.requests)+'</td><td class="num">'+n(r.failed)+'</td><td class="num">'+n(r.cached)+'</td><td class="num">'+n(r.in_tok)+'</td><td class="num">'+n(r.out_tok)+'</td><td class="num">'+usd(r.cost_micro)+'</td><td class="num">'+(r.avg_ms?n(r.avg_ms)+" ms":"—")+'</td></tr>'}).join("")||'<tr><td colspan="8" class="empty">داده‌ای نیست</td></tr>')+'</table></div>';
  h+=aiCfCard(d.cloudflare);
  h+='<div class="card tw" style="margin-bottom:12px"><h3>به تفکیک ارائه‌دهنده و مدل</h3><table><tr><th>ارائه‌دهنده</th><th>مدل</th><th>درخواست</th><th>ناموفق</th><th>توکن ورودی</th><th>توکن خروجی</th><th>هزینه</th></tr>'+
    (d.by_model.map(function(r){return '<tr><td>'+pname(r.provider)+'</td><td dir="ltr">'+esc(r.model||"—")+'</td><td class="num">'+n(r.requests)+'</td><td class="num">'+n(r.failed)+'</td><td class="num">'+n(r.in_tok)+'</td><td class="num">'+n(r.out_tok)+'</td><td class="num">'+usd(r.cost_micro)+'</td></tr>'}).join("")||'<tr><td colspan="7" class="empty">داده‌ای نیست</td></tr>')+'</table></div>';
  h+='<div class="card tw" style="margin-bottom:12px"><h3>پرهزینه‌ترین کاربران</h3><table><tr><th>کاربر</th><th>درخواست</th><th>هزینه</th></tr>'+
    (d.top_users.map(function(r){return '<tr><td dir="ltr">'+esc(r.email||r.user_id)+'</td><td class="num">'+n(r.requests)+'</td><td class="num">'+usd(r.cost_micro)+'</td></tr>'}).join("")||'<tr><td colspan="3" class="empty">داده‌ای نیست</td></tr>')+'</table></div>';
  h+='<div class="card tw"><h3>درخواست‌های ناموفق (۷ روز اخیر)</h3><table><tr><th>زمان</th><th>کاربر</th><th>قابلیت</th><th>ارائه‌دهنده</th><th>مدل</th><th>کش</th><th>نتیجه</th><th>توکن (ورودی/خروجی)</th><th>هزینه</th><th>زمان پاسخ</th></tr>'+
    (d.recent.map(function(r){return '<tr><td>'+esc(ftime(r.ts))+'</td><td dir="ltr">'+esc(r.email||String(r.user_id).slice(0,8))+'</td><td>'+esc(fname(r.feature))+'</td><td>'+pname(r.provider)+'</td><td dir="ltr">'+esc(r.model||"—")+'</td><td>'+(r.cached?"بله":"—")+'</td><td><span class="pill '+(r.ok?"ok":"bad")+'">'+(r.ok?"موفق":"ناموفق")+'</span></td><td class="num">'+n(r.in_tok)+" / "+n(r.out_tok)+'</td><td class="num">'+usd(r.cost_micro)+'</td><td class="num">'+(r.ms?n(r.ms)+" ms":"—")+'</td></tr>'}).join("")||'<tr><td colspan="10" class="empty">داده‌ای نیست</td></tr>')+'</table>'+
    '<div class="pager"><button class="btn sec sm" id="pg_prev"'+(d.page<=1?" disabled":"")+'>قبلی</button><span>صفحه '+n(d.page)+'</span><button class="btn sec sm" id="pg_next"'+(d.recent.length<d.page_size?" disabled":"")+'>بعدی</button></div></div>';
  return h;
}

function heavyView(d){
  var h=chips([["all","کل"],["range","بازه‌ی دلخواه"]],heavyMode,"data-hv");
  if(d.mode==="range")h+='<div class="note">آمارِ روزانه فقط ۳۰ روز نگه داشته می‌شود (تاریخ‌ها UTC).</div>';
  if(d.error)h+='<div class="note warn" dir="auto">'+esc(d.error)+'</div>';
  return h+'<div class="card tw"><h3>۵۰ کاربرِ پرمصرف</h3>'+tbl(["کاربر","درخواست","هزینه"],d.users.map(function(r){return '<tr data-u="'+esc(r.user_id)+'"><td dir="ltr">'+esc(r.email||r.user_id)+'</td><td class="num">'+n(r.requests)+'</td><td class="num">'+usd(Math.round((r.cost_usd||0)*1e6))+'</td></tr>'}),"داده‌ای نیست")+'</div>';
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
var TITLES={mk_bazaar:"مارکت بازار",mk_myket:"مارکت مایکت",mk_play:"Google Play",aisec:"سرویس هر بخش",dash:"داشبورد",ai:"گزارش مصرف هوش مصنوعی",heavy:"پرمصرف‌ها",pop:"رتبه‌بندی محبوبیت امکانات",users:"کاربران",pay:"پرداخت‌ها، اشتراک‌ها و اعتبارها",stories:"داستان‌ها",shared:"محتوای اشتراکی کاربران",words:"آمار لغات",convs:"آمار مکالمات",fin:"گزارش‌های مالی",aicfg:"مدل‌ها و زنجیره‌ها",subman:"مدیریت اشتراک",promo:"تبلیغات",limits:"سقف‌های مصرف",cf:"مصرف Cloudflare",supa:"مصرف Supabase",img:"تصویرسازهای AI"};
var SOON={};

// ── مرحله ۲: کاربران و پرداخت‌ها
var uid=null,U={q:"",status:"all",sort:"joined",page:1},payTab="tx",P={market:"",sku:"",status:"",q:"",page:1},S={status:"active",q:"",page:1},C={month:"",q:"",sort:"used",page:1},lastPay=[];
function iso(t){return t?new Date(t).toLocaleString("fa-IR"):"—"}
function pill(st){var m={pro:["ok","Pro فعال"],expired:["bad","Pro منقضی"],free:["","رایگان"]}[st]||["",st];return '<span class="pill '+m[0]+'">'+m[1]+'</span>'}
function pager(pg,size,len){return '<div class="pager"><button class="btn sec sm" data-pg="-1"'+(pg<=1?" disabled":"")+'>قبلی</button><span>صفحه '+n(pg)+'</span><button class="btn sec sm" data-pg="1"'+(len<size?" disabled":"")+'>بعدی</button></div>'}
function chips(list,cur,attr){return '<div class="bar">'+list.map(function(x){return '<span class="chip'+(cur===x[0]?" on":"")+'" '+attr+'="'+x[0]+'">'+x[1]+'</span>'}).join("")+'</div>'}
function usersView(d){
  if(!d.available)return '<div class="note warn">فهرست کاربران در دسترس نیست: '+esc(d.reason||"")+'<br>برای نمایش کاربران، Secret با نام SUPABASE_SERVICE_KEY را روی Worker تنظیم کنید.</div>';
  var sm=d.summary;
  var h='<div class="grid">'+stat("کل کاربران",n(sm.total))+stat("Pro فعال",n(sm.pro))+stat("Pro منقضی",n(sm.expired))+stat("رایگان",n(sm.free))+'</div>';
  h+='<div class="bar"><input id="u_q" placeholder="جست‌وجوی ایمیل یا شناسه" value="'+esc(U.q)+'" style="width:240px" dir="ltr"><button class="btn sm" id="u_go">جست‌وجو</button>'+
   '<select id="u_sort" style="width:auto"><option value="joined"'+(U.sort==="joined"?" selected":"")+'>جدیدترین عضو</option><option value="signin"'+(U.sort==="signin"?" selected":"")+'>آخرین ورود</option><option value="uses"'+(U.sort==="uses"?" selected":"")+'>بیشترین استفاده</option></select>'+
   '<button class="btn sec sm" id="u_refresh">تازه‌سازی از Supabase</button></div>';
  h+=chips([["all","همه"],["pro","Pro فعال"],["expired","Pro منقضی"],["free","رایگان"]],U.status,"data-us");
  h+='<div class="card tw"><div style="color:var(--mut);font-size:12.5px;margin-bottom:6px">'+n(d.matching)+' کاربر مطابق فیلتر. برای جزئیات روی ردیف بزنید.</div><table><tr><th>ایمیل</th><th>روش ورود</th><th>تاریخ عضویت</th><th>آخرین ورود</th><th>آخرین فعالیت (رویداد)</th><th>تعداد استفاده</th><th>اشتراک</th><th>پایان Pro</th></tr>'+
   (d.rows.map(function(r){return '<tr class="click" data-u="'+esc(r.id)+'"><td dir="ltr">'+esc(r.email||r.id.slice(0,8))+(r.banned?' <span class="pill bad">مسدود</span>':'')+'</td><td>'+esc(r.provider||"—")+'</td><td>'+esc(r.created_at?new Date(r.created_at).toLocaleDateString("fa-IR"):"—")+'</td><td>'+esc(r.last_sign_in_at?new Date(r.last_sign_in_at).toLocaleDateString("fa-IR"):"—")+'</td><td>'+esc(r.last_day||"—")+'</td><td class="num">'+n(r.uses)+'</td><td>'+pill(r.status)+'</td><td>'+(r.status==="free"?"—":(r.pro_until?esc(fdate(r.pro_until)):"نامحدود"))+'</td></tr>'}).join("")||'<tr><td colspan="8" class="empty">کاربری پیدا نشد</td></tr>')+'</table>'+pager(d.page,d.page_size,d.rows.length)+'</div>';
  return h;
}
function tbl(head,rows,empty){return '<div class="tw"><table><tr>'+head.map(function(x){return '<th>'+x+'</th>'}).join("")+'</tr>'+(rows.join("")||'<tr><td colspan="'+head.length+'" class="empty">'+(empty||"داده‌ای نیست")+'</td></tr>')+'</table></div>'}
function userDetailView(d){
  if(d.error)return '<button class="btn sec sm" id="u_back">← بازگشت</button><div class="note warn" style="margin-top:10px">کاربر پیدا نشد'+(d.reason?" ("+esc(d.reason)+")":"")+'</div>';
  var p=d.profile||{},sb=d.subscription,a=d.activity;
  var h='<button class="btn sec sm" id="u_back">← بازگشت به فهرست</button><h2 dir="ltr" style="margin:10px 0 2px;text-align:right">'+esc(p.email||d.id)+'</h2><div style="color:var(--mut);font-size:12px;direction:ltr;text-align:right;margin-bottom:10px">'+esc(d.id)+'</div>';
  if(!d.profile)h+='<div class="note warn">اطلاعات حساب از Supabase در دسترس نیست: '+esc(d.profile_reason||"")+'</div>';
  h+='<div class="grid">'+stat("تاریخ عضویت",esc(p.created_at?new Date(p.created_at).toLocaleDateString("fa-IR"):"—"))+stat("آخرین ورود",esc(p.last_sign_in_at?new Date(p.last_sign_in_at).toLocaleString("fa-IR"):"—"))+stat("روش ورود",esc(p.provider||"—"),p.confirmed?"ایمیل تأییدشده":"")+
    stat("اشتراک",pill(sb.status),sb.status==="free"?"":(sb.pro_until?"تا "+esc(fdate(sb.pro_until)):"نامحدود")+(sb.source?" · منبع: "+esc(sb.source):""))+
    stat("اولین/آخرین فعالیت",esc(a.first_day||"—")+" / "+esc(a.last_day||"—"),"از رویدادها")+stat("مجموع استفاده",n(a.uses))+'</div>';
  if(sb.note)h+='<div class="note">یادداشت اشتراک: '+esc(sb.note)+'</div>';
  h+='<div class="cols"><div class="card"><h3>سوابق خرید اشتراک</h3>'+tbl(["ثبت","مارکت","بسته","ماه","وضعیت","پایان Pro"],d.purchases.map(function(x){return '<tr><td>'+esc(ftime(x.created))+'</td><td>'+esc(x.market)+'</td><td dir="ltr">'+esc(x.sku)+'</td><td class="num">'+n(x.months)+'</td><td><span class="pill '+(x.granted?"ok":"bad")+'">'+(x.granted?"اعمال‌شده":"در انتظار")+'</span></td><td>'+(x.pro_until?esc(fdate(x.pro_until)):"—")+'</td></tr>'}),"خریدی ثبت نشده")+'</div>';
  h+='<div class="card"><h3>اعتبار ماهانه (سقف '+n(d.credits.cap)+')</h3>'+tbl(["ماه","مصرف","درصد","رسیدن به سقف"],d.credits.months.map(function(m){return '<tr><td>'+esc(m.month)+'</td><td class="num">'+n(m.used)+'</td><td class="num">'+n(m.used*100/d.credits.cap)+'٪</td><td>'+(m.capped_at?esc(ftime(m.capped_at)):"—")+'</td></tr>'}),"مصرفی ثبت نشده")+
    (d.credits.features.length?'<h3 style="margin-top:12px">مصرف '+esc(d.credits.features_month)+' به تفکیک قابلیت</h3>'+tbl(["قابلیت","اعتبار","تماس","رایگان پس از سقف"],d.credits.features.map(function(f){return '<tr><td>'+esc(fname(f.feature))+'</td><td class="num">'+n(f.credits)+'</td><td class="num">'+n(f.calls)+'</td><td class="num">'+n(f.free_calls)+'</td></tr>'})):'')+'</div></div>';
  h+='<div class="cols"><div class="card"><h3>استفاده در ۳۰ روز اخیر</h3>'+tbl(["امکان","تعداد","آخرین روز"],a.by_feature_30d.map(function(x){return '<tr><td>'+esc(fname(x.feature))+'</td><td class="num">'+n(x.uses)+'</td><td>'+esc(x.last_day)+'</td></tr>'}))+'</div>';
  h+='<div class="card"><h3>مصرف AI (از شروع ثبت)</h3>'+tbl(["قابلیت","درخواست","ناموفق","هزینه"],d.ai.map(function(x){return '<tr><td>'+esc(fname(x.feature))+'</td><td class="num">'+n(x.requests)+'</td><td class="num">'+n(x.failed)+'</td><td class="num">'+usd(x.cost_micro)+'</td></tr>'}))+'</div></div>';
  h+='<div class="cols"><div class="card"><h3>دستگاه‌ها</h3>'+tbl(["نوع","مدل","اولین","آخرین ارتباط","وضعیت"],d.devices.map(function(x){return '<tr><td>'+esc(x.type||"—")+'</td><td dir="ltr">'+esc(x.model||"—")+'</td><td>'+esc(fdate(x.created))+'</td><td>'+esc(ftime(x.last_seen))+'</td><td>'+(x.revoked?'<span class="pill bad">خارج‌شده</span>':'<span class="pill ok">فعال</span>')+'</td></tr>'}))+'</div>';
  h+='<div class="card"><h3>محتوای اشتراکی</h3>'+tbl(["نوع","نمایش","وضعیت","تعداد"],d.community.map(function(x){return '<tr><td>'+esc(x.kind)+'</td><td>'+esc(x.visibility)+'</td><td>'+esc(x.status)+'</td><td class="num">'+n(x.n)+'</td></tr>'}),"محتوایی اشتراک نگذاشته")+'</div></div>';
  h+='<div class="card"><h3>۲۰ رویداد اخیر</h3>'+tbl(["زمان","امکان","عملیات","نتیجه","منبع"],a.recent.map(function(x){return '<tr><td>'+esc(ftime(x.ts))+'</td><td>'+esc(fname(x.feature))+'</td><td>'+esc(OPS[x.op]||x.op)+'</td><td><span class="pill '+(x.ok?"ok":"bad")+'">'+(x.ok?"موفق":"ناموفق")+'</span></td><td>'+(x.src==="app"?"اپ":"سرور")+'</td></tr>'}))+'</div>';
  return h;
}
function payTabs(){return chips([["tx","تراکنش‌ها"],["subs","اشتراک‌ها"],["cred","اعتبارها"]],payTab,"data-pt")}
function payView(d){
  var h=payTabs();
  if(!d.users_available)h+='<div class="note warn">ایمیل کاربران در دسترس نیست (SUPABASE_SERVICE_KEY)؛ شناسه نمایش داده می‌شود.</div>';
  h+='<div class="note">فقط خریدهایی که مارکت (بازار/مایکت) برای آن‌ها تأیید داده و سرور ثبت کرده نمایش داده می‌شود؛ پرداخت‌های ناموفق یا لغوشده‌ی داخلِ مارکت در دیتابیس ثبت نمی‌شوند. «در انتظار» یعنی خرید تأیید شده ولی اشتراک هنوز اعمال نشده است.</div>';
  h+='<div class="bar"><select id="p_market" style="width:auto"><option value="">همه‌ی مارکت‌ها</option><option value="bazaar"'+(P.market==="bazaar"?" selected":"")+'>بازار</option><option value="myket"'+(P.market==="myket"?" selected":"")+'>مایکت</option></select>'+
    '<select id="p_status" style="width:auto"><option value="">همه‌ی وضعیت‌ها</option><option value="1"'+(P.status==="1"?" selected":"")+'>اعمال‌شده</option><option value="0"'+(P.status==="0"?" selected":"")+'>در انتظار</option></select>'+
    '<input id="p_sku" placeholder="بسته (مثلاً pro_1m)" value="'+esc(P.sku)+'" style="width:150px" dir="ltr"><input id="p_q" placeholder="ایمیل یا شناسه" value="'+esc(P.q)+'" style="width:190px" dir="ltr"><button class="btn sm" id="p_go">فیلتر</button><button class="btn sec sm" id="p_csv">خروجی CSV</button></div>';
  var rv=d.revenue||{};
  h+='<div class="grid">'+stat("تعداد خرید",n(d.totals.count))+stat("اعمال‌شده",n(d.totals.granted))+stat("در انتظار",n(d.totals.pending))+
     stat("درآمد تخمینی",rv.configured?(rv.total==null?"—":n(rv.total)+" "+esc(rv.currency||"")):"—",rv.configured?(rv.unpriced&&rv.unpriced.length?"قیمتِ تنظیم‌نشده: "+esc(rv.unpriced.join("، ")):"خریدهای اعمال‌شده × قیمتِ تنظیم‌شده"):"SKU_PRICES تنظیم نشده")+'</div>';
  h+='<div class="cols"><div class="card"><h3>به تفکیک بسته و مارکت</h3>'+tbl(["بسته","مارکت","تعداد","اعمال‌شده"],d.by_sku.map(function(x){return '<tr><td dir="ltr">'+esc(x.sku)+'</td><td>'+esc(x.market)+'</td><td class="num">'+n(x.n)+'</td><td class="num">'+n(x.granted)+'</td></tr>'}))+'</div><div class="card" id="pdet"><h3>جزئیات پرداخت</h3><div class="empty">روی یک تراکنش بزنید</div></div></div>';
  lastPay=d.rows;
  h+='<div class="card tw"><h3>تراکنش‌ها</h3><table><tr><th>زمان ثبت</th><th>کاربر</th><th>مارکت</th><th>بسته</th><th>ماه</th><th>وضعیت</th><th>پایان Pro</th></tr>'+
   (d.rows.map(function(x,i){return '<tr class="click" data-pi="'+i+'"><td>'+esc(ftime(x.created))+'</td><td dir="ltr">'+esc(x.email||x.user_id.slice(0,8))+'</td><td>'+esc(x.market)+'</td><td dir="ltr">'+esc(x.sku)+'</td><td class="num">'+n(x.months)+'</td><td><span class="pill '+(x.granted?"ok":"bad")+'">'+(x.granted?"اعمال‌شده":"در انتظار")+'</span></td><td>'+(x.pro_until?esc(fdate(x.pro_until)):"—")+'</td></tr>'}).join("")||'<tr><td colspan="7" class="empty">در این بازه خریدی ثبت نشده</td></tr>')+'</table>'+pager(d.page,d.page_size,d.rows.length)+'</div>';
  return h;
}
function payDetail(x){
  return '<h3>جزئیات پرداخت</h3>'+tbl(["مورد","مقدار"],[
   ["کاربر",'<span dir="ltr">'+esc(x.email||"—")+'</span> <a class="chip" data-u="'+esc(x.user_id)+'">پروفایل</a>'],["شناسه‌ی کاربر",'<span dir="ltr">'+esc(x.user_id)+'</span>'],["مارکت",esc(x.market)],["بسته",'<span dir="ltr">'+esc(x.sku)+'</span>'],["مدت",n(x.months)+" ماه"],
   ["زمان خرید (طبق مارکت)",esc(x.purchase_time?ftime(x.purchase_time):"—")],["زمان ثبت در سرور",esc(ftime(x.created))],["وضعیت",x.granted?"اشتراک اعمال شده":"تأییدشده، هنوز اعمال نشده"],["پایان Pro پس از این خرید",x.pro_until?esc(fdate(x.pro_until)):"—"],["کلید تراکنش (کوتاه‌شده)",'<span dir="ltr">'+esc(x.k)+'</span>']
  ].map(function(r){return '<tr><td>'+r[0]+'</td><td>'+r[1]+'</td></tr>'}));
}
function subsView(d){
  var h=payTabs()+chips([["active","فعال"],["expired","منقضی"],["all","همه"]],S.status,"data-ss");
  h+='<div class="bar"><input id="s_q" placeholder="ایمیل یا شناسه" value="'+esc(S.q)+'" style="width:220px" dir="ltr"><button class="btn sm" id="s_go">جست‌وجو</button></div>';
  h+='<div class="grid">'+stat("تعداد (طبق فیلتر)",n(d.total))+d.sources.map(function(x){return stat("منبع: "+(x.source||"نامشخص"),n(x.n))}).join("")+'</div>';
  h+='<div class="card tw"><table><tr><th>کاربر</th><th>پایان اعتبار</th><th>منبع</th><th>یادداشت</th><th>آخرین تغییر</th></tr>'+
    (d.rows.map(function(x){return '<tr class="click" data-u="'+esc(x.user_id)+'"><td dir="ltr">'+esc(x.email||x.user_id.slice(0,8))+'</td><td>'+(x.pro_until?esc(fdate(x.pro_until)):"نامحدود")+'</td><td>'+esc(x.source||"—")+'</td><td>'+esc(x.note||"—")+'</td><td>'+esc(x.updated?ftime(x.updated):"—")+'</td></tr>'}).join("")||'<tr><td colspan="5" class="empty">موردی نیست</td></tr>')+'</table>'+pager(d.page,d.page_size,d.rows.length)+'</div>';
  return h;
}
function credView(d){
  var h=payTabs()+'<div class="bar"><input type="month" id="c_m" value="'+esc(d.month)+'" style="width:auto"><input id="c_q" placeholder="ایمیل یا شناسه" value="'+esc(C.q)+'" style="width:200px" dir="ltr"><select id="c_sort" style="width:auto"><option value="used"'+(C.sort==="used"?" selected":"")+'>بیشترین مصرف</option><option value="capped"'+(C.sort==="capped"?" selected":"")+'>زودتر به سقف رسیده</option></select><button class="btn sm" id="c_go">اعمال</button></div>';
  h+='<div class="grid">'+stat("کاربران با مصرف",n(d.total))+stat("جمع اعتبار مصرف‌شده",n(d.totals.used))+stat("رسیده به سقف",n(d.totals.capped),"سقف ماهانه: "+n(d.cap))+'</div>';
  h+='<div class="cols"><div class="card"><h3>اعتبار به تفکیک قابلیت</h3>'+hbars(d.feature_totals.map(function(x){return{l:fname(x.feature),v:x.credits}}))+'</div></div>';
  h+='<div class="card tw"><table><tr><th>کاربر</th><th>مصرف</th><th>درصد سقف</th><th>رسیدن به سقف</th><th>قابلیت‌ها</th></tr>'+
    (d.rows.map(function(x){return '<tr class="click" data-u="'+esc(x.user_id)+'"><td dir="ltr">'+esc(x.email||x.user_id.slice(0,8))+'</td><td class="num">'+n(x.used)+" / "+n(d.cap)+'</td><td class="num">'+n(x.pct)+'٪</td><td>'+(x.capped_at?esc(ftime(x.capped_at)):"—")+'</td><td>'+(x.features.map(function(f){return esc(fname(f.feature))+": "+n(f.credits)}).join(" · ")||"—")+'</td></tr>'}).join("")||'<tr><td colspan="5" class="empty">مصرفی در این ماه ثبت نشده</td></tr>')+'</table>'+pager(d.page,d.page_size,d.rows.length)+'</div>';
  return h;
}

// ── مرحله ۳: محتوا (فقط‌خواندنی)
var K={},last=[];
var API3={stories:"stories",shared:"shared",words:"words",convs:"conversations"};
function f3(){return K[cur]||(K[cur]={page:1})}
function sel(k,label,list){var f=f3();return '<select data-f3="'+k+'" style="width:auto"><option value="">'+label+'</option>'+(list||[]).map(function(x){return '<option value="'+esc(x)+'"'+(f[k]===x?" selected":"")+'>'+esc(x)+'</option>'}).join("")+'</select>'}
var LANGS={en:"انگلیسی",fa:"فارسی",de:"آلمانی"},CK={daily:"روزمره",thematic:"موضوعی",primary:"مرحله‌ی تحصیلی"};
function usage3(u){
  if(!u||!u.available)return '<div class="note warn">آمار استفاده در دسترس نیست</div>';
  return '<div class="card" style="margin-bottom:12px"><h3>استفاده‌ی کاربران (<bdi>'+esc(u.from)+'</bdi> تا <bdi>'+esc(u.to)+'</bdi>)</h3><div class="grid">'+stat("دفعات استفاده",n(u.uses))+stat("کاربران یکتا",n(u.users))+'</div>'+
    tbl(["قابلیت","دفعات","کاربران"],u.features.map(function(x){return '<tr><td>'+esc(fname(x.feature))+'</td><td>'+n(x.uses)+'</td><td>'+n(x.users)+'</td></tr>'}),"در این بازه استفاده‌ای ثبت نشده")+'</div>';
}
function stats3(d){
  var h=usage3(d.usage);
  if(d.available===false)return h+'<div class="note warn">'+esc(d.reason)+'</div>';
  if(d.missing&&d.missing.length)h+='<div class="note warn">آمار ناقص است؛ جدول در دسترس نیست: '+esc(d.missing.join("، "))+'</div>';
  h+='<div class="grid">'+stat("کل مدخل‌های لغت",n(d.total))+stat("رایگان",n(d.free))+stat("پولی",n(d.paid))+'</div>';
  return h+'<div class="cols"><div class="card"><h3>لغاتِ دارای متن در هر زبان</h3>'+tbl(["زبان","تعداد"],d.languages.map(function(x){return '<tr><td>'+esc(LANGS[x.lang]||x.lang)+'</td><td>'+n(x.n)+'</td></tr>'}))+'</div>'+
    '<div class="card"><h3>به تفکیک سطح</h3>'+tbl(["سطح","رایگان","پولی"],d.levels.map(function(x){return '<tr><td>'+esc(x.level)+'</td><td>'+n(x.free)+'</td><td>'+n(x.paid)+'</td></tr>'}))+'</div></div>';
}
var KINDS={reply:"پاسخ پیام",regen:"پاسخ دوباره / ویرایش",hint:"راهنمای مکالمه",translate:"ترجمه‌ی AI در مکالمه",opener:"شروع‌کننده‌ی خودکار",summary:"خلاصه‌سازی حافظه",fix:"اصلاح خودکار ترجمه"};
function mins(ms){return n(ms/60000)+" دقیقه"}
function convView(d){
  var u=d.usage||{},s=d.ai_sessions||{};
  var h='<h3>۱) مکالمات آموزشی (بدون AI)</h3>';
  if(!u.available)h+='<div class="note warn">آمار ورود به تب در دسترس نیست</div>';
  else h+='<div class="grid">'+stat("ورود به تب مکالمه",n(u.uses),"ورود است، نه جلسه‌ی مکالمه")+stat("کاربران یکتای تب",n(u.users))+'</div>';
  h+='<div class="note">این تب صفحه‌ی آغازین اپ است؛ بازکردن اپ و بازگشت به آن هم «ورود» حساب می‌شود. باز شدن موضوع و درس، اولین پخش صوت، تکمیل درس و محبوبیت درس‌ها هنوز ثبت نمی‌شوند.</div>';
  if(d.available===false)h+='<div class="note warn">'+esc(d.reason)+'</div>';
  else h+='<div class="card" style="margin-bottom:12px"><h3>موضوع‌های موجود (فهرست محتوا، نه آمار استفاده)</h3><div class="grid">'+stat("کل موضوع‌ها",n(d.total))+stat("رایگان",n(d.free))+stat("پولی",n(d.paid))+'</div>'+
    tbl(["نوع","سطح","موضوع","رایگان"],d.groups.map(function(x){return '<tr><td>'+esc(CK[x.kind]||x.kind)+'</td><td>'+esc(x.level||"—")+'</td><td>'+n(x.n)+'</td><td>'+n(x.free)+'</td></tr>'}))+'</div>';
  h+='<h3>۲) مکالمات هوشمند</h3>';
  if(!s.available)return h+'<div class="note warn">آمار مکالمه‌ی AI در دسترس نیست</div>';
  var t=s.total;
  h+='<div class="grid">'+stat("جلسه",n(t.sessions))+stat("کاربران یکتا",n(t.users))+stat("نوبت رفت‌وبرگشت",n(t.turns))+stat("پاسخ موفق AI",n(t.replies),"شامل پاسخ دوباره و ویرایش")+stat("مدت تقریبی (فرعی)",mins(t.ms))+'</div>';
  h+='<div class="card tw">'+tbl(["نوع","جلسه","کاربران","نوبت","پاسخ موفق","مدت تقریبی"],s.features.map(function(x){return '<tr><td>'+esc(fname(x.feature))+'</td><td>'+n(x.sessions)+'</td><td>'+n(x.users)+'</td><td>'+n(x.turns)+'</td><td>'+n(x.replies)+'</td><td>'+mins(x.ms)+'</td></tr>'}))+'</div>';
  h+='<div class="note" style="margin-top:12px">'+(s.since?'ثبت نوبت‌ها از '+esc(fdate(s.since))+' شروع شده؛':'هنوز نوبتی ثبت نشده؛')+' فقط نسخه‌ی جدید اپ آن را می‌فرستد و گذشته بازسازی نمی‌شود. گفتگویی که هم چت و هم تماس داشته در هر دو ردیف می‌آید ولی در جمع یک جلسه است. مدت: جمع فاصله‌ی پاسخ‌ها، بدون مکث‌های بیش از '+n(s.idle_min)+' دقیقه.</div>';
  h+='<div class="card tw"><h3>درخواست‌های AI به تفکیک نوع (هزینه در گزارش مصرف AI)</h3>'+tbl(["نوع","زیر قابلیت","درخواست","موفق"],s.kinds.map(function(x){return '<tr><td>'+esc(KINDS[x.kind]||x.kind)+'</td><td>'+esc(fname(x.mode))+'</td><td>'+n(x.n)+'</td><td>'+n(x.ok_n)+'</td></tr>'}))+'</div>';
  return h;
}
function view3(d){
  if(cur==="convs")return convView(d);
  if(cur==="words")return stats3(d);
  if(d.available===false)return usage3(d.usage)+'<div class="note warn">'+esc(d.reason)+'</div>';
  last=d.rows;
  var h=usage3(d.usage)+
    '<div class="bar"><input data-f3="q" placeholder="جست‌وجوی عنوان یا سازنده" value="'+esc(f3().q||"")+'" style="width:220px">'+
    (cur==="shared"?sel("kind","همه‌ی انواع",d.kinds):"")+sel("lang","همه‌ی زبان‌ها",d.langs)+sel("level","همه‌ی سطح‌ها",d.levels)+'<button class="btn sm" id="go3">اعمال</button></div><div id="det3"></div>';
  var head=["عنوان","سازنده","تاریخ","زبان","سطح","نوع","انتشار","بازدید","ذخیره","گزارش"];
  var rows=d.rows.map(function(r,i){
    var c=[esc(r.title),esc(r.author||r.email||r.owner),esc(fdate(r.created)),esc(r.lang||"—"),esc(r.level||"—"),esc(r.kind),esc(pub(r)),n(r.views),n(r.saves),n(r.reports)];
    return '<tr class="click" data-i3="'+i+'">'+c.map(function(x,j){return '<td data-l="'+head[j]+'">'+x+'</td>'}).join("")+'</tr>'});
  return h+'<div class="card"><div>'+n(d.total)+' مورد · صفحه '+n(d.page)+'</div><div class="t3">'+tbl(head,rows,"موردی نیست")+'</div>'+
    '<div class="pager"><button class="btn sec sm" data-c3="-1"'+(d.page<=1?" disabled":"")+'>قبلی</button><button class="btn sec sm" data-c3="1"'+(d.page*d.size>=d.total?" disabled":"")+'>بعدی</button></div></div>';
}
function pub(r){return (r.visibility==="public"?"عمومی":r.visibility)+" · "+r.status+(r.admin_hidden?" · پنهان‌شده":"")}
function kv(o){return tbl(["مورد","مقدار"],o.filter(function(x){return x[1]!=null&&x[1]!==""}).map(function(x){return '<tr><td>'+x[0]+'</td><td style="white-space:pre-wrap" dir="auto">'+esc(typeof x[1]==="object"?JSON.stringify(x[1],null,2):x[1])+'</td></tr>'}))}
function show3(h){var el=$("#det3");el.innerHTML='<div class="card" style="margin-bottom:12px">'+h+'</div>';el.scrollIntoView({behavior:"smooth"})}
function open3(r){
  var v=cur;
  api("shared/item",{id:r.id}).then(function(d){
    if(cur!==v)return;
    var b=d.body||{};
    show3('<h3 dir="auto">'+esc(d.title)+'</h3>'+(d.email?'<a class="chip" data-u="'+esc(d.owner)+'">پروفایل سازنده</a>':'')+
      kv([["سازنده",d.author||d.email],["شناسه‌ی سازنده",d.owner],["زبان",d.lang],["سطح",d.level],["تاریخ انتشار",ftime(d.created)],["وضعیت",pub(d)],["بازدید",d.views],["ذخیره",d.saves],["گزارش",d.reports],["متن",typeof b==="string"?b:b.text||b.markdown||b]]));
  }).catch(function(e){if(cur===v)show3('خطا: '+esc(e.message))});
}

function setView(v){
  cur=v;
  document.querySelectorAll("nav a[data-v]").forEach(function(a){a.classList.toggle("on",a.dataset.v===v)});
  $("#nav").classList.remove("open");
  location.hash=v;
  $("#title").textContent=(TITLES[v]||(SOON[v]&&SOON[v][0])||"");
  if(SOON[v]){$("#rbar").innerHTML="";$("#view").innerHTML='<div class="card empty">'+esc(SOON[v][1])+'<br>این بخش در مرحله‌ی بعدی ساخته می‌شود و فعلاً داده‌ی نمایشی ندارد.</div>';return}
  renderBar();load();
}
function needsBar(){return !!API3[cur]||cur==="fin"||cur==="dash"||cur==="ai"||cur==="pop"||(cur==="heavy"&&heavyMode==="range")||(cur==="pay"&&payTab==="tx")}
var subQ="",subId="";
function subView(d){
  var h='<div class="card"><h3>جستجوی کاربر</h3><input class="wide" id="sm_q" dir="ltr" placeholder="ایمیل کامل یا شناسه" value="'+esc(subQ)+'"> <button class="btn sm" data-sm="find">جستجو</button></div>';
  if(!d.users_available)return h+'<div class="note warn">فهرست کاربران در دسترس نیست (SUPABASE_SERVICE_KEY).</div>';
  if(!d.found)return h+(subQ?'<div class="note">کاربری پیدا نشد.</div>':"");
  subId=d.user_id;var e=d.ent,on=e&&e.plan==="pro"&&(!e.pro_until||e.pro_until>d.now);
  var st=on?(e.pro_until?"Pro تا "+new Date(e.pro_until).toLocaleDateString("fa-IR"):"Pro نامحدود"):(e&&e.plan==="pro"?"منقضی‌شده":"رایگان");
  return h+'<div class="card"><p dir="ltr">'+esc(d.email)+"</p><p>"+st+"</p>"+[["m1","+۱ ماه"],["m3","+۳ ماه"],["m12","+۱۲ ماه"],["lifetime","نامحدود"],["revoke","لغو Pro"]].map(function(a){return '<button class="btn sm" data-sm="'+a[0]+'">'+a[1]+"</button> "}).join("")+"</div>";
}
$("#view").addEventListener("click",function(e){
  var a=e.target.dataset&&e.target.dataset.sm;if(!a||cur!=="subman")return;
  if(a==="find"){subQ=$("#sm_q").value.trim();load();return}
  if(!confirm("این تغییر روی اشتراک کاربر اعمال شود؟"))return;
  fetch("/admin/api/user-sub",{method:"POST",headers:{"X-Admin-Req":"1","Content-Type":"application/json"},credentials:"same-origin",body:JSON.stringify({user_id:subId,action:a})}).then(function(r){if(!r.ok)throw 0;load()}).catch(function(){alert("انجام نشد (اشتراک نامحدود با افزودن ماه تغییر نمی‌کند)")});
});
function promoView(d){
  var f=function(id,l,v){return "<p>"+l+'<br><input class="wide" id="'+id+'" value="'+esc(v)+'"></p>'};
  return '<div class="card">'+f("pr_title","عنوان",d.title)+f("pr_image","آدرس عکس (https، اختیاری)",d.image)+f("pr_link","لینک (https یا bazaar یا myket)",d.link)+
    '<p><label><input type="checkbox" id="pr_on"'+(d.on?" checked":"")+'> نمایش در اپ</label></p><button class="btn sm" id="pr_save">ذخیره</button></div>';
}
$("#view").addEventListener("click",function(e){
  if(e.target.id!=="pr_save"||cur!=="promo")return;
  var b={on:$("#pr_on").checked,title:$("#pr_title").value,image:$("#pr_image").value,link:$("#pr_link").value};
  fetch("/admin/api/promo",{method:"POST",headers:{"X-Admin-Req":"1","Content-Type":"application/json"},credentials:"same-origin",body:JSON.stringify(b)}).then(function(r){if(!r.ok)throw 0;load()}).catch(function(){alert("ذخیره نشد؛ عنوان و لینک‌ها را بررسی کنید")});
});
var adData={today:"",ads:[]},adPromo={},adEdit=null;
var AD_CAT={app:"اپلیکیشن",product:"محصول",service:"خدمات",brand:"برند"},AD_AUD={all:"همه",free:"فقط رایگان",pro:"فقط Pro"},AD_PL={home_top:"بالای صفحه‌ی اصلی",settings:"تنظیمات"},AD_CUR={IRT:"تومان",IRR:"ریال",USD:"دلار",EUR:"یورو"};
var AD_LINKS=[["link_web","لینک وب (https)"],["link_bazaar","لینک بازار (https یا bazaar)"],["link_myket","لینک مایکت (https یا myket)"],["link_play","لینک گوگل‌پلی (https یا market)"]];
var AD_ERR={incomplete:"عنوان، و برای تبلیغِ فعال دست‌کم یک لینک لازم است",bad_image:"لینک تصویر باید با https شروع شود",bad_link_web:"لینک وب درست نیست",bad_link_bazaar:"لینک بازار درست نیست",bad_link_myket:"لینک مایکت درست نیست",bad_link_play:"لینک گوگل‌پلی درست نیست",bad_date:"تاریخ درست نیست (پایان نباید قبل از شروع باشد)",bad_placement:"محل نمایش درست نیست",not_found:"انجام نشد (برای فعال‌سازی دست‌کم یک لینک لازم است)"};
var J_FMT=new Intl.DateTimeFormat("en-US-u-ca-persian",{timeZone:"UTC",year:"numeric",month:"numeric",day:"numeric"});
function jParts(t){var o={};J_FMT.formatToParts(new Date(t)).forEach(function(p){o[p.type]=parseInt(p.value,10)});return o}
function two(x){return (x<10?"0":"")+x}
function g2j(s){if(!s)return "";var p=jParts(Date.parse(s+"T00:00:00Z"));return p.year+"/"+two(p.month)+"/"+two(p.day)}
function latin(s){return String(s).split("").map(function(c){var k=c.charCodeAt(0);if(k>=1776&&k<=1785)return String(k-1776);if(k>=1632&&k<=1641)return String(k-1632);return c}).join("").trim()}
function j2g(s){
  var a=latin(s).split("-").join("/").split("/").map(Number),y=a[0],m=a[1],d=a[2];
  if(a.length!==3||!(y>=1300&&y<=1600&&m>=1&&m<=12&&d>=1&&d<=31))return "";
  var base=Date.UTC(y+621,2,21)+((m<=7?(m-1)*31:186+(m-7)*30)+d-1)*86400000;
  for(var i=-3;i<=3;i++){var t=base+i*86400000,p=jParts(t);if(p.year===y&&p.month===m&&p.day===d)return new Date(t).toISOString().slice(0,10)}
  return "";
}
function adDate(s){return s?g2j(s)+' (<span dir="ltr">'+esc(s)+'</span>)':"—"}
function adStatus(a){
  if(!a.active)return ["bad","غیرفعال"];
  if(a.start_date&&a.start_date>adData.today)return ["bad","زمان‌بندی‌شده"];
  if(a.end_date&&a.end_date<adData.today)return ["bad","تمام‌شده"];
  return ["ok","در حال نمایش"];
}
function adStats(a){
  var row=function(label,k){var v=a["views_"+k]||0,c=a["clicks_"+k]||0;return label+": "+v.toLocaleString("fa-IR")+" بازدید، "+c.toLocaleString("fa-IR")+" کلیک"+(v?" ("+(c*100/v).toLocaleString("fa-IR",{maximumFractionDigits:1})+"٪)":"")};
  return '<p class="mut">📊 '+[row("امروز","today"),row("۷ روز","7"),row("۳۰ روز","30"),row("کل","all")].join("<br>")+'</p>';
}
function adsView(r){adData=r[0];adPromo=r[1];adEdit=null;return adsHtml()}
function adsHtml(){
  var h=adEdit?adForm(adEdit):'<p><button class="btn" data-ad="new">+ افزودن تبلیغ</button></p>';
  if(!adEdit)h+='<div class="note">'+(adData.stats_since?"آمار بازدید و کلیک از "+adDate(adData.stats_since)+" ثبت شده است.":"هنوز بازدید یا کلیکی ثبت نشده است.")+'</div>';
  h+=adData.ads.map(function(a,i){
    var st=adStatus(a),pl=a.placements.split(",").map(function(p){return AD_PL[p]||p}).join("، ");
    var btn=function(act,label,off){return '<button class="btn sec sm" data-ad="'+act+'" data-id="'+a.id+'"'+(off?" disabled":"")+'>'+label+'</button> '};
    return '<div class="card ad"><h3>'+esc(a.title)+' <span class="pill '+st[0]+'">'+st[1]+'</span></h3>'+
      (a.description?'<p>'+esc(a.description)+'</p>':"")+
      '<p class="mut">'+esc(AD_CAT[a.category]||a.category)+" • "+esc(pl)+" • مخاطب: "+esc(AD_AUD[a.audience]||a.audience)+'</p>'+
      '<p class="mut">شروع: '+adDate(a.start_date)+'<br>پایان: '+adDate(a.end_date)+'</p>'+
      (a.advertiser||a.amount?'<p class="mut">تبلیغ‌دهنده: '+esc(a.advertiser||"—")+(a.amount?" • "+Number(a.amount).toLocaleString("fa-IR")+" "+esc(AD_CUR[a.currency]||a.currency):"")+'</p>':"")+
      adStats(a)+
      btn("up","▲",i===0)+btn("down","▼",i===adData.ads.length-1)+btn("toggle",a.active?"غیرفعال کردن":"فعال کردن")+btn("edit","ویرایش")+btn("del","حذف")+'</div>';
  }).join("")||'<div class="empty">هنوز تبلیغی ثبت نشده است</div>';
  return h+'<h3 class="adsep">کارت نسخه‌های فعلی اپ</h3><div class="note">نسخه‌ی فعلی اپ فقط همین کارت را نشان می‌دهد؛ فهرست بالا بعد از به‌روزرسانی اپ نمایش داده می‌شود.</div>'+promoView(adPromo);
}
function adForm(a){
  var inp=function(k,l,type,extra){return '<label for="ad_'+k+'">'+l+'</label><input id="ad_'+k+'" type="'+(type||"text")+'" value="'+esc(a[k])+'"'+(extra||"")+'>'};
  var sel=function(k,l,map){return '<label for="ad_'+k+'">'+l+'</label><select id="ad_'+k+'">'+Object.keys(map).map(function(v){return '<option value="'+v+'"'+(a[k]===v?" selected":"")+'>'+map[v]+'</option>'}).join("")+'</select>'};
  var date=function(k,l){return '<label>'+l+' — شمسی (مثلاً 1405/10/03)</label><input id="ad_j_'+k+'" dir="ltr" data-j="'+k+'" value="'+g2j(a[k])+'"><label>'+l+' — میلادی</label><input id="ad_'+k+'" type="date" data-g="'+k+'" value="'+esc(a[k])+'">'};
  var cur_pl=String(a.placements).split(",");
  var pls=Object.keys(AD_PL).concat(cur_pl.filter(function(p){return p&&!AD_PL[p]}));
  var url=' dir="ltr"';
  return '<div class="card ad wide"><h3>'+(a.id?"ویرایش تبلیغ":"تبلیغ جدید")+'</h3>'+
    inp("title","عنوان","text",' maxlength="80"')+inp("description","توضیحات","text",' maxlength="300"')+inp("image","لینک تصویر (https)","url",url)+
    AD_LINKS.map(function(x){return inp(x[0],x[1],"url",url)}).join("")+
    sel("category","نوع",AD_CAT)+sel("audience","مخاطب",AD_AUD)+
    '<label>محل نمایش</label>'+pls.map(function(p){return '<label><input type="checkbox" data-pl="'+esc(p)+'"'+(cur_pl.indexOf(p)>=0?" checked":"")+'> '+esc(AD_PL[p]||p)+'</label>'}).join("")+
    inp("sort","ترتیب نمایش (عدد کمتر = بالاتر)","number")+date("start_date","تاریخ شروع")+date("end_date","تاریخ پایان")+
    inp("advertiser","نام تبلیغ‌دهنده")+inp("contact","اطلاعات تماس")+inp("contract","اطلاعات قرارداد")+inp("amount","مبلغ","number",' min="0"')+sel("currency","واحد پول",AD_CUR)+
    '<label><input type="checkbox" id="ad_active"'+(a.active?" checked":"")+'> فعال</label>'+
    '<p><button class="btn" data-ad="save">ذخیره</button> <button class="btn sec" data-ad="cancel">انصراف</button></p></div>';
}
function adPost(body){
  return fetch("/admin/api/ads",{method:"POST",headers:{"X-Admin-Req":"1","Content-Type":"application/json"},credentials:"same-origin",body:JSON.stringify(body)})
    .then(function(r){return r.json().then(function(j){if(!r.ok)throw new Error(j.error);return j})});
}
function adFail(e){alert(AD_ERR[e.message]||"ذخیره نشد")}
function adShow(){$("#view").innerHTML=adsHtml()}
$("#view").addEventListener("change",function(e){
  var t=e.target,d=t.dataset||{};if(cur!=="promo")return;
  if(d.g)$("#ad_j_"+d.g).value=g2j(t.value);
  if(d.j){var g=j2g(t.value);$("#ad_"+d.j).value=g;if(g)t.value=g2j(g);else if(t.value.trim())alert("تاریخ شمسی درست نیست")}
});
$("#view").addEventListener("click",function(e){
  var t=e.target,act=t.dataset&&t.dataset.ad;if(!act||cur!=="promo")return;
  var id=Number(t.dataset.id),list=adData.ads,i=list.findIndex(function(x){return x.id===id}),a=list[i];
  if(act==="new"){adEdit={title:"",description:"",image:"",link_web:"",link_bazaar:"",link_myket:"",link_play:"",category:"app",audience:"all",placements:"home_top",sort:list.length,start_date:"",end_date:"",advertiser:"",contact:"",contract:"",amount:0,currency:"IRT",active:0};adShow();return}
  if(act==="edit"){adEdit=a;adShow();window.scrollTo(0,0);return}
  if(act==="cancel"){adEdit=null;adShow();return}
  if(act==="save"){
    var b={action:"save",id:adEdit.id};
    ["title","description","image","link_web","link_bazaar","link_myket","link_play","category","audience","sort","start_date","end_date","advertiser","contact","contract","amount","currency"].forEach(function(k){b[k]=$("#ad_"+k).value});
    if(["start_date","end_date"].some(function(k){var j=$("#ad_j_"+k).value.trim();return j&&j2g(j)!==b[k]})){alert("تاریخ شمسی درست نیست");return}
    b.active=$("#ad_active").checked;
    b.placements=Array.prototype.filter.call(document.querySelectorAll("[data-pl]"),function(c){return c.checked}).map(function(c){return c.dataset.pl});
    if(!b.placements.length){alert("دست‌کم یک محل نمایش را انتخاب کنید");return}
    t.disabled=true;adPost(b).then(load).catch(function(err){t.disabled=false;adFail(err)});return;
  }
  if(act==="toggle"){adPost({action:"active",id:id,active:!a.active}).then(load).catch(adFail);return}
  if(act==="del"){if(confirm("این تبلیغ حذف شود؟"))adPost({action:"delete",id:id}).then(load).catch(adFail);return}
  if(act==="up"||act==="down"){
    var order=list.slice(),j=act==="up"?i-1:i+1;order[i]=order[j];order[j]=a;
    t.disabled=true;
    order.reduce(function(p,x,n){return x.sort===n?p:p.then(function(){return adPost({action:"sort",id:x.id,sort:n})})},Promise.resolve()).then(load).catch(function(err){adFail(err);load()});
  }
});
// سقف‌ها: [کلید, برچسب فارسی, توضیحِ عدد]
var LIM_FREE="رایگان: کل عمر (۰ = بسته)",LIM_FD="رایگان: در روز (۰ = بدون سقف روزانه)",LIM_PD="Pro: در روز (۰ = بدون سقف)";
function limF(k,pro){var a=[["FREE_LIMIT_"+k,LIM_FREE],["DAILY_"+k,LIM_FD]];if(pro)a.push(["PRO_DAILY_"+k,LIM_PD]);return a}
var LIM_GROUPS=[
["سقف کل هوش مصنوعی (ماهانه و روزانه)","روی همه‌ی بخش‌ها با هم. امتیاز فقط برای درخواستی کم می‌شود که واقعاً به AI برسد: داستان ۱۰، یوتیوب ۳، تماس و گرامر ۲، ترجمه، چت و مثال از ۱ امتیاز (پیش‌فرض).",[
["PRO_MONTHLY_CREDITS","Pro: استفاده از AI در ماه (امتیاز)","خالی = ۹۰۰۰ ، ۰ = بدون سقف"],
["FREE_MONTHLY_CREDITS","رایگان: استفاده از AI در ماه (امتیاز)","۰ یا خالی = بدون سقف ماهانه"],
["PRO_USER_DAILY_AI","Pro: استفاده از AI در روز","۰ = بدون سقف"],
["USER_DAILY_AI","رایگان: استفاده از AI در روز","۰ = بدون سقف"]]],
["ترجمه (سهم مشترک همه‌ی بخش‌های ترجمه)","شامل: تب دروس، تب لغات، کاوش (ترجمه‌ی داستان، text ،link ،picture ،PDF ،SRT)، ترجمه‌ی مثال‌ها، رفرش ترجمه، پاسخ ذره‌بین، Content-to-Conversation (فقط مدیر، بدون سقف). این‌ها سقف جدا و سقف ماهانه‌ی جدا ندارند؛ ماهانه از امتیاز بالا کم می‌شود.",[
["DAILY_TRANSLATE","رایگان: ترجمه‌ی جدید (کش‌نشده) در روز","۰ = بدون سقف"],
["PRO_DAILY_TRANSLATE","Pro: ترجمه‌ی جدید (کش‌نشده) در روز","۰ = همان عدد رایگان"],
["LIMIT_TRANSLATE","همه: درخواست ترجمه‌ی متنی در روز (با کش)","خالی یا ۰ = ۴۰۰۰"]]],
["کاوش: وارد کردن text / link / picture / PDF / SRT","یک شمارنده‌ی مشترک برای هر پنج نوع. خودِ ترجمه‌ی متن از سهم «ترجمه» کم می‌شود. برای Pro سقف تعداد وارد کردن وجود ندارد.",limF("IMPORT")],
["داستان‌ساز","کاوش: ساختن داستان",limF("STORY",1).concat([["STORY_DAILY_LIMIT","همه (رایگان و Pro): داستان در روز","خالی = ۳ ، کمترین مقدار ۱. برای Pro عدد کمتر بین این و سقف Pro اعمال می‌شود"]])],
["مثال‌ساز","ساخت مثال",limF("EXAMPLE",1)],
["گرامر با AI","",limF("GRAMMAR",1)],
["چت / مکالمه‌ی متنی / بحث با AI","هر نشست ۳۰ دقیقه‌ای یک استفاده حساب می‌شود.",limF("CHAT",1)],
["مکالمه با AI (تماس صوتی و تصویری)","هر نشست ۳۰ دقیقه‌ای یک استفاده حساب می‌شود.",limF("VIDEOCALL",1).concat([
["FREE_CALL_SENTENCES","رایگان: جمله در هر تماس (کاربر + AI)","۰ = بدون سقف"],
["FREE_CALL_SECONDS","رایگان: طول هر تماس (ثانیه)","۰ = بدون سقف"],
["PRO_CALL_SENTENCES","Pro: جمله‌ی تماس در روز (کاربر + AI)","۰ = بدون سقف"]])],
["ترجمه‌ی زنده","در اپِ فعلی ویژه‌ی Pro است. برای Pro سقف جدا ندارد.",limF("LIVE")],
["ترجمه‌ی ذره‌بین","در اپِ فعلی ویژه‌ی Pro است. برای Pro سقف جدا ندارد.",limF("MAGNIFIER")],
["ترجمه‌ی یوتیوب","در اپِ فعلی ویژه‌ی Pro است (جز ویدیوهای پیشنهادی). هر نشست ۶۰ دقیقه‌ای یک استفاده است.",limF("YTSUB",1)],
["سقف‌های فنی و ایمنی","",[
["FREE_LIMIT","رایگان: سقف کل عمرِ پیش‌فرضِ هر بخش","برای بخشی که عدد جدا ندارد؛ خالی = ۲"],
["LIMIT_AI","همه: درخواست AI ، زیرنویس و تشخیص گفتار در روز","خالی یا ۰ = ۶۰۰"],
["LIMIT_TTS","همه: صدای آنلاین در روز","خالی یا ۰ = ۴۰۰۰"],
["GLOBAL_HARD_AI","کل کاربران: سقف سخت AI در روز","خالی = ۶۰۰۰۰ ، ۰ = خاموش"]]]];
function limView(d){
  var by={},used={};d.limits.forEach(function(x){by[x.name]=x});
  var row=function(f){var x=by[f[0]];if(!x)return "";used[f[0]]=1;return '<p><b>'+f[1]+'</b>'+(x.saved?" ✎":"")+(f[2]?'<br><small>'+f[2]+'</small>':"")+'<br><small dir="ltr">'+x.name+'</small><br><input type="number" min="0" data-cfg="'+x.name+'" value="'+esc(x.value)+'"> <button class="btn sm" data-save="'+x.name+'">ذخیره</button>'+(x.saved?' <button class="btn sm" data-reset="'+x.name+'">پیش‌فرض</button>':"")+'</p>'};
  var card=function(t,note,rows){return '<div class="card" style="margin-bottom:12px"><h3>'+t+'</h3>'+(note?'<p><small>'+note+'</small></p>':"")+rows+'</div>'};
  var h='<div class="note">خالی یعنی مقدار پیش‌فرض. معنی عدد ۰ زیر هر مورد نوشته شده. VIP و مدیر از سقف‌های کاربر معاف‌اند. ✎ یعنی از پنل تغییر کرده.</div>';
  h+=LIM_GROUPS.map(function(g){return card(g[0],g[1],g[2].map(row).join(""))}).join("");
  var rest=d.limits.filter(function(x){return !used[x.name]}).map(function(x){return row([x.name,x.name])}).join("");
  return h+(rest?card("سایر","",rest):"");
}
function partsView(d){
  return '<div class="card"><h3>هر قسمتِ اپ الان با چه مدلی کار می‌کند</h3><p>برای تغییر، کارتی را که نامش زیر هر قسمت آمده پایین‌تر ویرایش کنید. قسمت‌هایی که یک کارت دارند با هم تغییر می‌کنند.</p>'+
    (d.parts||[]).map(function(p){return '<p><b>'+esc(p.name)+'</b>'+(p.note?'<br><small>'+esc(p.note)+'</small>':'')+'</p>'+
      p.settings.map(function(s){var n=0;return '<p><small>کارت: '+esc(s.title)+(s.saved?' ✎':'')+'</small></p><p dir="ltr">'+
        s.models.map(function(m){return m.key?(++n)+'. '+esc(m.provider)+' — '+esc(m.model):'<s>'+esc(m.provider)+'</s> (no key)'}).join('<br>')+'</p>'}).join('')+'<hr>'}).join('')+'</div>';
}
function secView(d){
  var keys=d.providers.map(function(p){return '<span dir="ltr">'+p.name+'</span>'+(p.key==="missing"?' (بدون کلید)':'')}).join('، ');
  return '<div class="note">سرویس‌ها را به ترتیب اولویت و با ویرگول بنویسید. برای انتخاب مدل، بعد از نام سرویس دونقطه بگذارید: <span dir="ltr">deepseek:deepseek-flash,groq</span>. خالی یعنی پیش‌فرض. اعمال تا حدود ۳۰ ثانیه؛ ترجمه‌های کش‌شده دوباره ترجمه نمی‌شوند. کاربری که امتیازش تمام شده فقط مدل‌های رایگان می‌گیرد.<br>نام‌های مجاز: '+keys+'</div>'+partsView(d)+
    d.sections.map(function(x){return '<div class="card"><h3>'+x.label+(x.saved?' ✎':'')+'</h3><p dir="ltr"><input class="wide" data-cfg="'+x.name+'" value="'+esc(x.saved?x.value:'')+'" placeholder="'+esc(x.def)+'"></p><p>فعلاً: <span dir="ltr">'+esc(x.saved?x.value:x.def)+'</span></p><button class="btn sm" data-save="'+x.name+'">ذخیره</button>'+(x.saved?' <button class="btn sm" data-reset="'+x.name+'">پیش‌فرض</button>':'')+'</div>'}).join('');
}
function cfgView(d){
  var rows=function(l){return l.map(function(x){return '<p dir="ltr"><b>'+x.name+'</b>'+(x.saved?" ✎":"")+'<br><input class="wide" data-cfg="'+x.name+'" value="'+esc(x.value)+'"> <button class="btn sm" data-save="'+x.name+'">ذخیره</button>'+(x.saved?' <button class="btn sm" data-reset="'+x.name+'">پیش‌فرض</button>':"")+"</p>"}).join("")};
  var st={set:"کلید دارد",missing:"بدون کلید",free:"کلید نمی‌خواهد"};
  return '<div class="note">نام سرویس‌ها را به ترتیب اولویت و با ویرگول بنویسید. ✎ یعنی از پنل تغییر کرده. اعمال تا حدود ۳۰ ثانیه. ترجمه‌های کش‌شده دوباره ترجمه نمی‌شوند.</div>'+
    '<div class="card"><h3>زنجیره‌ها</h3>'+rows(d.chains)+'</div><div class="card"><h3>سرویس‌ها</h3>'+d.providers.map(function(p){return '<p><span dir="ltr">'+p.name+"</span> — "+st[p.key]+"</p>"}).join("")+
    '</div><div class="card"><h3>مدل‌ها (خالی = پیش‌فرض کد)</h3>'+rows(d.models)+"</div>";
}
$("#view").addEventListener("click",function(e){
  var s=e.target.dataset||{},k=s.save||s.reset;if(!k||(cur!=="aisec"&&cur!=="aicfg"&&cur!=="limits"))return;
  var v=s.reset?"":document.querySelector('[data-cfg="'+k+'"]').value;
  fetch("/admin/api/ai-config",{method:"POST",headers:{"X-Admin-Req":"1","Content-Type":"application/json"},credentials:"same-origin",body:JSON.stringify({name:k,value:v})}).then(function(r){if(!r.ok)throw 0;load()}).catch(function(){alert("ذخیره نشد؛ نام سرویس یا مدل را بررسی کنید")});
});
function finView(d){
  var num=function(x){return Math.round(x).toLocaleString("fa-IR")};
  var cost=function(u){return d.rate?num(u*d.rate):"—"};
  var row=function(l,t){return [l,num(t.count),num(t.revenue),"$"+t.usd.toFixed(3),cost(t.usd),d.rate?'<bdi class="'+(t.revenue-t.usd*d.rate<0?"neg":"pos")+'">'+num(t.revenue-t.usd*d.rate)+'</bdi>':"—"]};
  var tb=function(h,rows){return '<div class="xs"><table><tr>'+h.map(function(x){return "<th>"+x+"</th>"}).join("")+"</tr>"+(rows.map(function(r){return "<tr>"+r.map(function(c){return '<td class="num">'+c+"</td>"}).join("")+"</tr>"}).join("")||'<tr><td colspan="'+h.length+'">داده‌ای نیست</td></tr>')+"</table></div>"};
  var card=function(t,b){return '<div class="card"><h3>'+t+"</h3>"+b+"</div>"};
  var H=["دوره","خرید","درآمد (تومان)","هزینه‌ی API ($)","هزینه (تومان)","مانده (تومان)"];
  var sorted=function(o){return Object.keys(o).sort().reverse().map(function(k){return row(esc(k),o[k])})};
  var h='<div class="note">درآمد = تعداد خرید × قیمت فعلی. هزینه‌ی API تخمینی است (توکن × تعرفه‌ی AI_PRICING؛ سرویسِ بدون تعرفه صفر است). هزینه‌ی واقعی: ثبت نشده. نرخ فعلی روی همه‌ی تاریخ‌ها اعمال می‌شود. روزها به وقت UTC.</div>';
  if(d.total.unpriced)h+='<div class="note warn">'+num(d.total.unpriced)+" خرید قیمت ندارد و در درآمد حساب نشده.</div>";
  h+=card("جمع",tb(H,[row("کل",d.total),row("بازه‌ی انتخابی",d.range)]));
  h+=card("بازار و مایکت",tb(["مارکت","خرید (کل)","درآمد (کل)","خرید (بازه)","درآمد (بازه)"],Object.keys(d.markets).map(function(k){var m=d.markets[k];return [esc(k),num(m.total.count),num(m.total.revenue),num(m.range.count),num(m.range.revenue)]})));
  h+=card("اشتراک‌ها",tb(["فعال","منقضی"],[[num(d.subs.active),num(d.subs.expired)]]));
  h+=card("ماهانه",tb(H,sorted(d.months)))+card("روزانه (بازه)",tb(H,sorted(d.days)));
  h+=card("هزینه‌ی هر API",tb(["API","کل ($)","کل (تومان)","بازه (تومان)"],Object.keys(d.providers).map(function(k){var p=d.providers[k];return [esc(k),p.total.toFixed(3),cost(p.total),cost(p.range)]})));
  h+=card("قیمت محصولات (تومان)",Object.keys(d.skus).map(function(k){return '<p dir="ltr">'+esc(k)+' <input type="number" min="0" data-price="'+esc(k)+'" value="'+(d.skus[k]==null?"":d.skus[k])+'"> <button class="btn sm" data-fin="'+esc(k)+'">ذخیره</button></p>'}).join("")||"هنوز خریدی ثبت نشده است.");
  return h;
}
$("#view").addEventListener("click",function(e){
  var k=e.target.dataset&&e.target.dataset.fin;if(!k||cur!=="fin")return;
  var body={sku:k,price:document.querySelector('[data-price="'+k+'"]').value};
  fetch("/admin/api/finance",{method:"POST",headers:{"X-Admin-Req":"1","Content-Type":"application/json"},credentials:"same-origin",body:JSON.stringify(body)}).then(function(r){if(!r.ok)throw 0;load()}).catch(function(){alert("ذخیره نشد")});
});
// ── مصرف Cloudflare
var cfForce=false;
function size(b){b=Number(b)||0;var u=b>=1073741824?[1073741824," GB"]:b>=1048576?[1048576," MB"]:[1024," KB"];return (b/u[0]).toLocaleString("fa-IR",{maximumFractionDigits:2})+u[1]}
function cfBar(used,max){
  var p=max?used*100/max:0,c=p>=90?"var(--bad)":p>=70?"var(--acc)":"var(--ok)",w=Math.min(100,used?Math.max(1,p):0);
  // SVG: چون CSP پنل استایلِ درون‌خطی (style="") را اجرا نمی‌کند
  return '<svg class="cfb" viewBox="0 0 100 10" preserveAspectRatio="none"><rect width="100" height="10" fill="var(--line)"/><rect x="'+(100-w)+'" width="'+w+'" height="10" fill="'+c+'"/></svg><div class="cfs">'+p.toFixed(p<10?2:0)+'٪ مصرف شده</div>';
}
function cfCard(title,m,max,fmt,period,freeInfo,paidInfo){
  var h='<div class="card"><h3>'+title+'</h3>';
  if(m.used==null)return h+'<div class="note warn" dir="auto">دریافت نشد: '+esc(m.err)+'</div></div>';
  var over=m.used>max,near=!over&&m.used>=max*0.7;
  h+='<span class="pill '+(over||near?"bad":"ok")+'">'+(over?"از سقف گذشته":near?"نزدیک سقف":"در محدوده‌ی سقف")+'</span>'+cfBar(m.used,max);
  h+='<div>مصرف‌شده: <b>'+fmt(m.used)+'</b> از '+fmt(max)+'</div><div>باقی‌مانده: <b>'+fmt(Math.max(0,max-m.used))+'</b></div>';
  h+='<div class="cfs">'+period+'<br>'+freeInfo+'<br>'+paidInfo+'</div>';
  return h+'</div>';
}
function cfView(d){
  if(!d.available)return '<div class="note warn">برای دیدن مصرف، این Secretها روی Worker تنظیم نیست: <bdi>'+esc(d.missing.join(", "))+'</bdi><br>توکن باید دسترسی <bdi>Account Analytics: Read</bdi> داشته باشد.</div>';
  var L=d.limits,M=d.meters,paid=d.plan==="paid";
  var daily="سهمیه‌ی روزانه؛ ساعت ۰۰:۰۰ UTC (۳:۳۰ بامداد تهران) صفر می‌شود.";
  var period=paid?"سهمیه‌ی همین ماه":daily;
  var stop=function(x){return paid?"بیشتر از سقف: خودکار شارژ می‌شود.":"رایگان: اگر تمام شود، "+x+" تا روز بعد (هزینه‌ای کم نمی‌شود)."};
  var price=function(x){return (paid?"قیمت مازاد: ":"با پلن پولی (حداقل ۵$ در ماه): ")+x};
  var errs=["requests","rowsRead","neurons","storage"].some(function(k){return M[k].err});
  var h='<div class="note">پلن فعلی: <b>'+(paid?"پولی (Workers Paid)":"رایگان")+'</b> · اعداد مربوط به کل اکانت Cloudflare است و ممکن است چند دقیقه تأخیر داشته باشد. دریافت: '+esc(ftime(d.at))+' <button class="btn sec sm" id="cf_refresh">تازه‌سازی</button></div>';
  if(errs)h+='<div class="note warn">بعضی آمارها دریافت نشد. اگر خطا مربوط به دسترسی است، در Cloudflare به توکن <bdi>CF_API_TOKEN</bdi> دسترسی <bdi>Account → Account Analytics → Read</bdi> بدهید.</div>';
  h+='<div class="cols">';
  h+=cfCard("درخواست‌های Worker",M.requests,L.requests,n,period,stop("اپ خطا می‌دهد"),price("۰٫۳۰$ هر یک میلیون"));
  h+=cfCard("Workers AI (نورون)",M.neurons,L.neurons,n,daily,paid?"تا ۱۰ هزار در روز رایگان است.":stop("مدل‌های Cloudflare جواب نمی‌دهند"),price("۰٫۰۱۱$ هر ۱۰۰۰ نورون"));
  h+=cfCard("دیتابیس D1: ردیف خوانده‌شده",M.rowsRead,L.rowsRead,n,period,stop("دیتابیس خطا می‌دهد"),price("۰٫۰۰۱$ هر یک میلیون"));
  h+=cfCard("دیتابیس D1: ردیف نوشته‌شده",M.rowsWritten,L.rowsWritten,n,period,stop("ذخیره در دیتابیس خطا می‌دهد"),price("۱$ هر یک میلیون"));
  h+=cfCard("فضای دیتابیس D1",M.storage,L.storage,size,"فضای ذخیره‌شده (صفر نمی‌شود)",paid?"تا ۵ گیگ شامل پلن است.":"رایگان تا ۵ گیگ؛ هر دیتابیس حداکثر ۵۰۰ مگابایت.",price("۰٫۷۵$ هر گیگ در ماه"));
  h+=cfCard("تعداد دیتابیس‌ها",M.databases,L.databases,n,"دیتابیس‌هایی که در ۷ روز اخیر آمار داشته‌اند","رایگان تا ۱۰ دیتابیس.","");
  h+=cfCard("متغیرها و Secretهای Worker",M.envVars,L.envVars,n,"سقف تعداد برای هر Worker","اگر پر شود، دیپلوی شکست می‌خورد.",paid?"":"پلن پولی: تا ۱۲۸ عدد");
  h+='<div class="card"><h3>تبدیل تصویر (Images)</h3><p>سقف رایگان: <b>'+n(L.images)+'</b> تبدیل در ماه</p><div class="cfs">مصرف این بخش اینجا خوانده نمی‌شود؛ در داشبورد Cloudflare بخش Images ببینید.<br>'+price("۰٫۵۰$ هر ۱۰۰۰ تبدیل")+'</div></div></div>';
  var lines=function(title,m,color){return '<div class="card"><h3>'+title+'</h3>'+(m.err?'<div class="empty">—</div>':line([{label:title,color:color,pts:m.series}]))+'</div>'};
  h+='<div class="cols">'+lines("درخواست‌ها (۷ روز)",M.requests,"var(--c3)")+lines("نورون AI (۷ روز)",M.neurons,"var(--c4)")+lines("ردیف خوانده‌شده (۷ روز)",M.rowsRead,"var(--c2)")+lines("ردیف نوشته‌شده (۷ روز)",M.rowsWritten,"var(--c1)")+'</div>';
  h+='<div class="card cfm"><h3>امروز به تفکیک Worker</h3>'+tbl(["Worker","درخواست","خطا","CPU میانه","CPU صدک ۹۹"],d.scripts.map(function(x){return '<tr><td dir="ltr">'+esc(x.name)+'</td><td>'+n(x.requests)+'</td><td>'+n(x.errors)+'</td><td dir="ltr">'+x.cpu50.toFixed(1)+' ms</td><td dir="ltr">'+x.cpu99.toFixed(1)+' ms</td></tr>'}))+
    '<div class="cfs">سقف CPU در پلن '+(paid?"پولی ۳۰ ثانیه":"رایگان ۱۰ میلی‌ثانیه")+' برای هر درخواست است.</div></div>';
  h+='<div class="cols"><div class="card"><h3>حجم هر دیتابیس</h3>'+tbl(["شناسه","حجم","سقف هر دیتابیس"],d.databases.map(function(x){return '<tr><td dir="ltr">'+esc(String(x.id).slice(0,8))+'</td><td>'+size(x.bytes)+'</td><td>'+size(L.dbSize)+'</td></tr>'}))+'</div>';
  h+='<div class="card"><h3>نورون امروز به تفکیک مدل</h3>'+tbl(["مدل","نورون"],d.models.map(function(x){return '<tr><td dir="ltr">'+esc(x.model)+'</td><td>'+n(x.neurons)+'</td></tr>'}))+'</div></div>';
  return h;
}
$("#view").addEventListener("click",function(e){if(e.target.id==="cf_refresh"&&cur==="cf"){cfForce=true;load()}});
// ── مصرف Supabase (سهمیه‌ها طبق صفحه‌ی قیمتِ Supabase؛ اگر تغییر کرد همین‌جا عوض کن)
var SUPA={free:{name:"رایگان",db:500*1048576,storage:1073741824,mau:50000,egress:5},pro:{name:"Pro",db:8*1073741824,storage:100*1073741824,mau:100000,egress:250}};
var SUPA_PRICE={base:25,db:0.125,storage:0.0213,mau:0.00325,egress:0.09};
var supaPlan="free",supaRefresh=false,supaLast=null;
try{if(localStorage.getItem("supaPlan")==="pro")supaPlan="pro"}catch(e){}
function bytes(b){if(b==null)return "—";var u=["B","KB","MB","GB","TB"],i=0;b=Number(b);while(b>=1024&&i<4){b/=1024;i++}return new Intl.NumberFormat("fa-IR",{maximumFractionDigits:i>1?2:0}).format(b)+" "+u[i]}
function meter(pct){var c=pct>=95?"var(--bad)":pct>=80?"var(--acc)":"var(--ok)";return '<svg width="100%" height="10" style="display:block;direction:ltr"><rect width="100%" height="10" rx="5" fill="var(--line)"/><rect width="'+Math.min(100,pct).toFixed(1)+'%" height="10" rx="5" fill="'+c+'"/></svg>'}
function supaCard(title,used,quota,fmt,overUnit,price){
  var h='<div class="card"><h3>'+title+'</h3>';
  if(used==null)return h+'<div class="empty">در دسترس نیست</div></div>';
  var pct=used*100/quota,over=used-quota;
  var st=over>0?["bad","از سهمیه گذشته"]:pct>=80?["bad","نزدیک سقف"]:["ok","داخل سهمیه"];
  h+=meter(pct)+'<p>مصرف‌شده: <b>'+fmt(used)+'</b> از '+fmt(quota)+' ('+new Intl.NumberFormat("fa-IR",{maximumFractionDigits:1}).format(pct)+'٪)<br>باقی‌مانده: <b>'+fmt(Math.max(0,-over))+'</b></p><span class="pill '+st[0]+'">'+st[1]+'</span>';
  if(over>0)h+=supaPlan==="free"?'<p>برای ادامه باید Pro بخرید (از $'+SUPA_PRICE.base+' در ماه).</p>':'<p>هزینه‌ی اضافه‌ی تقریبی: <b>$'+(over/overUnit*price).toFixed(2)+'</b> در ماه</p>';
  return h+'</div>';
}
function supaView(d){
  supaLast=d;
  if(!d.available)return '<div class="note warn">'+esc(d.reason||"در دسترس نیست")+'</div>';
  var s=d.sql||{},m=d.metrics||{},q=SUPA[supaPlan];
  var h='<div class="bar">'+Object.keys(SUPA).map(function(k){return '<span class="chip'+(supaPlan===k?" on":"")+'" data-sp="'+k+'">پلن '+SUPA[k].name+'</span>'}).join("")+' <button class="btn sec sm" id="sp_ref">به‌روزرسانی</button></div>';
  h+='<div class="note">پلنِ پروژه‌ی خودتان را انتخاب کنید (از Supabase خوانده نمی‌شود). آخرین دریافت: '+esc(ftime(d.at))+'</div>';
  if(!s.available)h+='<div class="note warn">'+(s.reason==="no_sql"?"فایل supabase/admin_usage.sql را یک‌بار در Supabase → SQL Editor اجرا کنید تا حجم فایل‌ها، کاربر فعال ماه و اتصال‌ها دیده شود.":"آمار دیتابیس دریافت نشد: "+esc(s.reason))+'</div>';
  if(!m.available)h+='<div class="note warn">آمار رم و دیسک دریافت نشد: '+esc(m.reason||"")+'</div>';
  var db=s.available?s.db_bytes:(m.available?m.db_bytes:null);
  var mau=s.available?s.mau:(d.users?d.users.signed_in_month:null);
  h+='<div class="cols">'+supaCard("حجم دیتابیس",db,q.db,bytes,1073741824,SUPA_PRICE.db)+
    supaCard("فضای فایل‌ها (Storage)",s.available?s.storage_bytes:null,q.storage,bytes,1073741824,SUPA_PRICE.storage)+
    supaCard("کاربران فعال این ماه (تقریبی)",mau,q.mau,n,1,SUPA_PRICE.mau)+'</div>';
  var res=function(t,total,free){if(total==null||free==null)return stat(t,"—");return '<div class="card stat"><span>'+t+'</span><b>'+bytes(total-free)+'</b><small>از '+bytes(total)+' · باقی‌مانده '+bytes(free)+'</small>'+meter((total-free)*100/total)+'</div>'};
  h+='<div class="grid">'+res("رم",m.mem_total,m.mem_available)+res("دیسک",m.disk_total,m.disk_available)+
    stat("بار CPU (۵ دقیقه)",m.load5!=null&&m.cpus?n(m.load5*100/m.cpus)+"٪":"—",m.cpus?n(m.cpus)+" هسته":"")+
    stat("اتصال‌های دیتابیس",s.available?n(s.connections):"—",s.available?"از "+n(s.max_connections):"")+
    stat("کل کاربران",d.users?n(d.users.total):s.available?n(s.users_total):"—")+
    stat("تعداد فایل‌ها",s.available?n(s.storage_files):"—")+'</div>';
  var link="https://supabase.com/dashboard/project/"+(d.ref||"_")+"/settings/billing/usage";
  h+='<div class="card" style="margin-bottom:12px"><h3>ترافیک خروجی (Egress)</h3>Supabase این عدد را از طریق API نمی‌دهد. سهمیه‌ی پلن '+q.name+': '+n(q.egress)+' گیگابایت در ماه'+(supaPlan==="pro"?"، بیشتر از آن هر گیگ $"+SUPA_PRICE.egress:"")+'.<br><a href="'+esc(link)+'" target="_blank" rel="noopener">دیدن مصرف واقعی و صورت‌حساب در داشبورد Supabase</a></div>';
  h+='<div class="card tw" style="margin-bottom:12px"><h3>کجا رایگان است و کجا شارژ می‌خواهد</h3><table><tr><th>منبع</th><th>رایگان</th><th>Pro ($'+SUPA_PRICE.base+' در ماه)</th><th>بیشتر از سهمیه‌ی Pro</th></tr>'+
    [["دیتابیس","500 MB","8 GB دیسک","$"+SUPA_PRICE.db+" / GB"],["فایل‌ها","1 GB","100 GB","$"+SUPA_PRICE.storage+" / GB"],["کاربر فعال ماهانه","50,000","100,000","$"+SUPA_PRICE.mau+" / کاربر"],["ترافیک خروجی","5 GB","250 GB","$"+SUPA_PRICE.egress+" / GB"]].map(function(r){return '<tr>'+r.map(function(c,i){return '<td'+(i?' dir="ltr"':'')+'>'+c+'</td>'}).join("")+'</tr>'}).join("")+'</table><p>پروژه‌ی رایگان بعد از حدود یک هفته بی‌فعالیتی متوقف می‌شود. ارتقای رم و CPU فقط در پلن پولی ممکن است.</p></div>';
  if(s.available&&s.tables)h+='<div class="card tw"><h3>بزرگ‌ترین جدول‌ها</h3>'+tbl(["جدول","حجم"],s.tables.map(function(t){return '<tr><td dir="ltr">'+esc(t.name)+'</td><td class="num">'+bytes(t.bytes)+'</td></tr>'}))+'</div>';
  return h;
}
$("#view").addEventListener("click",function(e){
  if(cur!=="supa")return;
  if(e.target.id==="sp_ref"){supaRefresh=true;load();return}
  var k=e.target.dataset&&e.target.dataset.sp;if(!k)return;
  supaPlan=k;try{localStorage.setItem("supaPlan",k)}catch(x){}
  $("#view").innerHTML=supaView(supaLast);
});
// ── تصویرسازهای AI
var imgForce=false;
var IMG={cloudflare:"Cloudflare (Flux)",pollinations:"Pollinations",horde:"AI Horde"};
function imgDec(x){return new Intl.NumberFormat("fa-IR",{maximumFractionDigits:4}).format(Number(x)||0)}
function imgView(d){
  var P=d.pollinations,H=d.horde,C=d.cloudflare;
  var h='<div class="note">روزها و سقف‌ها به وقت UTC هستند (۳:۳۰ بامداد تهران صفر می‌شوند). دریافت: '+esc(ftime(d.at))+' <button class="btn sec sm" id="img_refresh">تازه‌سازی</button></div>';
  if(P.configured&&P.balance!=null&&P.images_left<50)h+='<div class="note warn">موجودی Pollinations رو به پایان است؛ حدود '+n(P.images_left)+' عکس دیگر.</div>';
  h+='<div class="grid">'+stat("عکس ساخته‌شده امروز",n(d.totals.today))+stat("این ماه",n(d.totals.month))+stat("کل عکس‌ها",n(d.totals.total),"حجم تقریبی "+size(d.totals.bytes))+
    stat("موضوع‌های ثابت بدون عکس",n(d.fixed.left),n(d.fixed.done)+" از "+n(d.fixed.total)+" ساخته شده")+
    stat("درخواست‌های در انتظار",n(d.pending.n),n(d.pending.failed)+" مورد با خطا")+'</div>';
  h+='<div class="cols">'+d.providers.map(function(p){
    var st=!p.enabled?["bad","غیرفعال"]:p.resting?["bad","در استراحت تا "+esc(ftime(p.resting))]:p.left===0?["bad","امروز تمام شده"]:["ok","فعال"];
    var x='<div class="card"><h3>'+IMG[p.name]+'</h3><span class="pill '+st[0]+'">'+st[1]+'</span>'+cfBar(p.tried,p.cap)+
      '<div>تلاش امروز: <b>'+n(p.tried)+'</b> از سقف '+n(p.cap)+'</div><div>عکس قابل ساخت امروز (تقریبی): <b>'+n(p.left)+'</b></div>'+
      '<div>ساخته‌شده: امروز '+n(p.today)+' · ماه '+n(p.month)+' · کل '+n(p.total)+'</div>';
    if(p.name==="cloudflare")x+='<div class="cfs">'+(C.neurons_used==null?"مصرف نورون دریافت نشد (بخش مصرف Cloudflare را ببینید).":"نورون امروز کل اکانت: "+n(C.neurons_used)+" از "+n(C.neurons_max)+"؛ کافی برای حدود "+n(C.images_left_neurons)+" عکس.")+'</div>';
    if(p.name==="pollinations"){
      if(!P.configured)x+='<div class="cfs">Secret با نام <bdi>POLLINATIONS_API_KEY</bdi> تنظیم نشده است.</div>';
      else if(P.balance==null)x+='<div class="note warn">'+(P.err==="no_permission"?"کلید دسترسی <bdi>account:balance</bdi> ندارد.":"موجودی دریافت نشد: "+esc(P.err||""))+'</div>';
      else x+='<p>موجودی: <b>'+imgDec(P.balance)+'</b> Pollen'+fxTag(P.balance)+(P.account?'<br>رایگان: '+imgDec(P.account.tier)+' · خریداری‌شده: '+imgDec(P.account.paid):"")+'<br>عکس باقی‌مانده با این موجودی: <b>'+n(P.images_left)+'</b></p>';
      x+='<div class="cfs">هر عکس تقریباً '+imgDec(P.price)+' Pollen · هزینه‌ی تخمینی عکس‌های ساخته‌شده: '+imgDec(P.spent_est)+' Pollen'+fxTag(P.spent_est)+'</div>';
    }
    if(p.name==="horde")x+='<div class="cfs">'+(!H.configured?"حساب ناشناس (رایگان، صف کندتر).":H.kudos==null?"کودوس دریافت نشد: "+esc(H.err||""):"کودوس حساب "+esc(H.username)+": "+n(H.kudos))+'<br>رایگان است و شارژ پولی ندارد.</div>';
    return x+'</div>';
  }).join("")+'</div>';
  h+='<div class="card cfm"><h3>شارژهای Pollinations (ثبت دستی)</h3><p>مجموع شارژ ثبت‌شده: <b>'+imgDec(d.charges.total)+'</b> Pollen (حدود دلار)'+fxTag(d.charges.total)+'</p>'+
    '<input id="img_amount" type="number" min="0" step="any" class="wide" placeholder="مقدار شارژ جدید"> <button class="btn sm" id="img_add">ثبت شارژ</button> '+(d.charges.list.length?'<button class="btn sec sm" id="img_undo">حذف آخرین</button>':"")+
    '<div class="cfs">بعد از هر خرید در enter.pollinations.ai مقدار را اینجا ثبت کنید. ثبت اینجا چیزی نمی‌خرد.</div>'+
    tbl(["تاریخ","مقدار"],d.charges.list.map(function(c){return '<tr><td>'+esc(ftime(c.at))+'</td><td class="num">'+imgDec(c.amount)+'</td></tr>'}),"شارژی ثبت نشده")+'</div>';
  h+='<div class="card"><h3>۱۴ روز اخیر (ساخته‌شده / تلاش)</h3>'+tbl(["روز"].concat(d.providers.map(function(p){return IMG[p.name]})),d.days.map(function(x){
    return '<tr><td dir="ltr">'+x.day+'</td>'+x.rows.map(function(r){return '<td class="num">'+n(r.made)+' / '+n(r.tried)+'</td>'}).join("")+'</tr>'}))+'</div>';
  return h;
}
$("#view").addEventListener("click",function(e){
  if(cur!=="img")return;
  var id=e.target.id;
  if(id==="img_refresh"){imgForce=true;load();return}
  if(id!=="img_add"&&id!=="img_undo")return;
  if(id==="img_undo"&&!confirm("آخرین شارژ ثبت‌شده حذف شود؟"))return;
  e.target.disabled=true;
  var body=id==="img_undo"?{undo:true}:{amount:$("#img_amount").value};
  fetch("/admin/api/images",{method:"POST",headers:{"X-Admin-Req":"1","Content-Type":"application/json"},credentials:"same-origin",body:JSON.stringify(body)}).then(function(r){if(!r.ok)throw 0;load()}).catch(function(){e.target.disabled=false;alert("ذخیره نشد؛ مقدار را بررسی کنید")});
});
// ── نرخ دلار: کنار هر مبلغ دلاری معادل تومان می‌آید (بدون اجرای ایجنت)
var FX=0,FX_VIEWS={dash:1,ai:1,users:1,fin:1,cf:1,supa:1,img:1};
function fxNum(s){return String(s).replace(/[۰-۹]/g,function(d){return "۰۱۲۳۴۵۶۷۸۹".indexOf(d)}).replace(/[٠-٩]/g,function(d){return "٠١٢٣٤٥٦٧٨٩".indexOf(d)}).replace(/هزار/g,"000").replace(/[٫\\/]/g,".").replace(/[,٬\\s$]/g,"")}
function fxMoney(v){return "≈ "+v.toLocaleString("fa-IR",{maximumFractionDigits:v<10?2:0})+" تومان"}
function fxTag(v){return '<span class="tm" data-usd="'+(Number(v)||0)+'"></span>'}
function fxFill(){
  document.querySelectorAll(".tm[data-usd]").forEach(function(e){e.textContent=FX?fxMoney(Number(e.dataset.usd)*FX):""});
  var u=Number(fxNum($("#fx_usd").value));$("#fx_out").textContent=FX&&u>0?fxMoney(u*FX):"—";
}
// مبلغ‌هایی مثل $0.05 یا ۰٫۳۰$ را در متنِ صفحه پیدا می‌کند
function fxScan(){
  var w=document.createTreeWalker($("#view"),NodeFilter.SHOW_TEXT),list=[],t;
  while((t=w.nextNode())){if(t.nodeValue.indexOf("$")>=0&&!t.parentNode.closest("svg,select,input,textarea,.tm"))list.push(t)}
  list.forEach(function(node){
    var re=/\\$\\s?(\\d[\\d,]*(?:\\.\\d+)?)|([0-9۰-۹]+(?:[.٫][0-9۰-۹]+)?)\\s?\\$/g,s=node.nodeValue,m,last=0,f=document.createDocumentFragment();
    while((m=re.exec(s))){
      f.appendChild(document.createTextNode(s.slice(last,re.lastIndex)));last=re.lastIndex;
      var x=document.createElement("span");x.className="tm";x.dataset.usd=Number(fxNum(m[1]||m[2]));f.appendChild(x);
    }
    if(last){f.appendChild(document.createTextNode(s.slice(last)));node.parentNode.replaceChild(f,node)}
  });
  fxFill();
}
function fxLoad(){
  api("finance",{from:R.from,to:R.to}).then(function(d){if(d.rate&&document.activeElement!==$("#fx_rate")){FX=d.rate;$("#fx_rate").value=d.rate;fxFill()}}).catch(function(){});
}
function fxSave(){
  var v=Number(fxNum($("#fx_rate").value));
  if(!(v>0&&v<1e9)){$("#fx_msg").textContent="نرخ را به عدد وارد کن.";return}
  fetch("/admin/api/finance",{method:"POST",headers:{"X-Admin-Req":"1","Content-Type":"application/json"},credentials:"same-origin",body:JSON.stringify({usd_toman:v})})
  .then(function(r){if(!r.ok)throw 0;FX=v;$("#fx_msg").textContent="نرخ ذخیره شد ✅";if(cur==="fin")load();else fxFill()})
  .catch(function(){$("#fx_msg").textContent="ذخیره نشد؛ دوباره امتحان کن."});
}
$("#fx_rate").addEventListener("input",function(){var v=Number(fxNum(this.value));FX=v>0&&v<1e9?v:0;$("#fx_msg").textContent="برای ماندگار شدن نرخ، «ذخیره» را بزن.";fxFill()});
$("#fx_rate").addEventListener("keydown",function(e){if(e.key==="Enter")fxSave()});
$("#fx_save").addEventListener("click",fxSave);
$("#fx_usd").addEventListener("input",fxFill);

function load(){
  var my=++busy;
  $("#fx").classList.toggle("hide",!FX_VIEWS[cur]);
  $("#rbar").style.display=needsBar()?"":"none";
  $("#view").innerHTML='<div class="empty">در حال بارگذاری…</div>';
  var p;
  if(cur==="dash")p=api("overview",{from:R.from,to:R.to}).then(dash);
  else if(cur==="ai")p=api("ai",{from:R.from,to:R.to,feature:aiF.feature,provider:aiF.provider,ok:aiF.ok,q:aiF.q,page:aiF.page}).then(aiView);
  else if(cur==="heavy")p=api("heavy",{mode:heavyMode,from:R.from,to:R.to}).then(heavyView);
  else if(cur==="users"){p=uid?api("user",{id:uid}).then(userDetailView,function(e){if(String(e.message)==="HTTP 404")return userDetailView({error:"not_found"});throw e}):api("users",{q:U.q,status:U.status,sort:U.sort,page:U.page,refresh:U.refresh?1:""}).then(usersView);U.refresh=false}
  else if(cur==="pay"){
    if(payTab==="tx")p=api("payments",{from:R.from,to:R.to,market:P.market,sku:P.sku,status:P.status,q:P.q,page:P.page}).then(payView);
    else if(payTab==="subs")p=api("subscriptions",{status:S.status,q:S.q,page:S.page}).then(subsView);
    else p=api("credits",{month:C.month,q:C.q,sort:C.sort,page:C.page}).then(credView);
  }
  else if(cur==="subman")p=api("user-sub",{q:subQ}).then(subView);
  else if(cur==="promo")p=Promise.all([api("ads"),api("promo")]).then(adsView);
  else if(cur==="limits")p=api("ai-config").then(limView);
  else if(cur==="supa"){p=api("supabase",{refresh:supaRefresh?1:""}).then(supaView);supaRefresh=false}
  else if(cur.indexOf("mk_")===0)p=mkSub?api("store",{market:cur.slice(3),id:mkSub.id,view:mkSub.view}).then(mkSub.view==="stats"?statsView:pageView):api("markets",{market:cur.slice(3)}).then(mkView);
  else if(cur==="aisec")p=api("ai-config").then(secView);
  else if(cur==="aicfg")p=api("ai-config").then(cfgView);
  else if(cur==="cf"){p=api("cf-usage",{refresh:cfForce?1:""}).then(cfView);cfForce=false}
  else if(cur==="img"){p=api("images",{refresh:imgForce?1:""}).then(imgView);imgForce=false}
  else if(cur==="fin")p=api("finance",{from:R.from,to:R.to}).then(finView);
  else if(API3[cur])p=api(API3[cur],Object.assign({from:R.from,to:R.to},f3())).then(view3);
  else p=api("popularity",{from:R.from,to:R.to,kind:popKind}).then(popView);
  p.then(function(h){if(my===busy){$("#view").innerHTML=h;if(cur!=="fin")fxScan()}}).catch(function(e){if(String(e.message)!=="401"&&my===busy)$("#view").innerHTML='<div class="note warn">خطا در دریافت اطلاعات ('+esc(e.message)+')</div>'});
}
$("#view").addEventListener("click",function(e){
  var t=e.target;
  var uel=t.closest&&t.closest("[data-u]");
  if(API3[cur]&&!uel){
    if(t.id==="go3"){document.querySelectorAll("[data-f3]").forEach(function(x){f3()[x.dataset.f3]=x.value.trim()});f3().page=1;load();return}
    if(t.dataset.c3){f3().page+=Number(t.dataset.c3);load();return}
    var r3=t.closest("tr[data-i3]");if(r3)open3(last[Number(r3.dataset.i3)]);
    return}
  if(uel){uid=uel.dataset.u;if(cur!=="users"){cur="users";document.querySelectorAll("nav a[data-v]").forEach(function(a){a.classList.toggle("on",a.dataset.v==="users")});$("#title").textContent=TITLES.users}load();window.scrollTo(0,0);return}
  if(t.id==="u_back"){uid=null;load();return}
  if(t.dataset&&t.dataset.hv){heavyMode=t.dataset.hv;load();return}
  if(t.id==="u_go"){U.q=$("#u_q").value;U.sort=$("#u_sort").value;U.page=1;load();return}
  if(t.id==="u_refresh"){U.refresh=true;load();return}
  if(t.dataset&&t.dataset.us){U.status=t.dataset.us;U.page=1;load();return}
  if(t.dataset&&t.dataset.pt){payTab=t.dataset.pt;load();$("#rbar").style.display=needsBar()?"":"none";return}
  if(t.dataset&&t.dataset.ss){S.status=t.dataset.ss;S.page=1;load();return}
  if(t.dataset&&t.dataset.pg){var dl=Number(t.dataset.pg);
    if(cur==="users")U.page=Math.max(1,U.page+dl);else if(payTab==="tx")P.page=Math.max(1,P.page+dl);else if(payTab==="subs")S.page=Math.max(1,S.page+dl);else C.page=Math.max(1,C.page+dl);
    load();return}
  if(t.id==="p_go"){P.market=$("#p_market").value;P.status=$("#p_status").value;P.sku=$("#p_sku").value.trim();P.q=$("#p_q").value.trim();P.page=1;load();return}
  if(t.id==="s_go"){S.q=$("#s_q").value.trim();S.page=1;load();return}
  if(t.id==="c_go"){C.month=$("#c_m").value;C.q=$("#c_q").value.trim();C.sort=$("#c_sort").value;C.page=1;load();return}
  if(t.id==="p_csv"){var q2="from="+R.from+"&to="+R.to+"&format=csv&market="+$("#p_market").value+"&status="+$("#p_status").value+"&sku="+encodeURIComponent($("#p_sku").value)+"&q="+encodeURIComponent($("#p_q").value);
    fetch("/admin/api/payments?"+q2,{headers:{"X-Admin-Req":"1"},credentials:"same-origin"}).then(function(r){return r.blob()}).then(function(b){var a=document.createElement("a");a.href=URL.createObjectURL(b);a.download="payments-"+R.from+"_"+R.to+".csv";a.click();setTimeout(function(){URL.revokeObjectURL(a.href)},3000)});return}
  var pr=t.closest&&t.closest("tr[data-pi]");
  if(pr){$("#pdet").innerHTML=payDetail(lastPay[Number(pr.dataset.pi)]);return}
  if(t.dataset&&t.dataset.k){popKind=t.dataset.k;load();return}
  var tr=t.closest&&t.closest("tr[data-f]");
  if(tr){api("popularity/detail",{feature:tr.dataset.f,from:R.from,to:R.to}).then(function(d){$("#pdet").innerHTML=popDetail(d);$("#pdet").scrollIntoView({behavior:"smooth"})});return}
  if(t.id==="f_go"){aiF.feature=$("#f_feature").value;aiF.ok=$("#f_ok").value;aiF.q=$("#f_q").value;aiF.provider=$("#f_prov").value;aiF.page=1;load()}
  if(t.id==="pg_prev"){aiF.page=Math.max(1,aiF.page-1);load()}
  if(t.id==="pg_next"){aiF.page++;load()}
  if(t.id==="f_csv"){var qs="from="+R.from+"&to="+R.to+"&format=csv&feature="+encodeURIComponent($("#f_feature").value)+"&ok="+$("#f_ok").value+"&q="+encodeURIComponent($("#f_q").value)+"&provider="+encodeURIComponent($("#f_prov").value);
    fetch("/admin/api/ai?"+qs,{headers:{"X-Admin-Req":"1"},credentials:"same-origin"}).then(function(r){return r.blob()}).then(function(b){var a=document.createElement("a");a.href=URL.createObjectURL(b);a.download="ai-"+R.from+"_"+R.to+".csv";a.click();setTimeout(function(){URL.revokeObjectURL(a.href)},3000)})}
});
$("#nav").addEventListener("click",function(e){var a=e.target.closest("a[data-v]");if(a){uid=null;mkSub=null;setView(a.dataset.v)}});
$("#mb").addEventListener("click",function(){$("#nav").classList.toggle("open")});
$("#out").addEventListener("click",function(){fetch("/admin/api/logout",{method:"POST",headers:{"X-Admin-Req":"1"},credentials:"same-origin"}).then(showLogin)});

// ── مدیریت مارکت‌ها (مرحله ۱: فقط ثبت دستی و نمایش)
var mkData=null;
var MK_ERR={bad_name:"نام برنامه لازم است",bad_package:"نام بسته درست نیست (مثل com.example.app)",duplicate:"این نام بسته قبلاً ثبت شده",bad_link:"لینک باید https و متعلق به پنل همین مارکت باشد",not_found:"برنامه پیدا نشد"};
function mkInput(id,label,val,ltr){return '<label for="'+id+'">'+label+'</label><input id="'+id+'" value="'+esc(val)+'"'+(ltr?' dir="ltr"':'')+'>'}
function mkView(d){
  mkData=d;var c=d.connection;
  var h='<div class="note">وضعیت اتصال: <span class="pill bad">متصل نیست</span> — اطلاعات دستی ثبت می‌شود و چیزی به مارکت ارسال یا از آن دریافت نمی‌شود.'+
    (c.iap_configured===null?'':'<br>کلید تأیید پرداخت درون‌برنامه‌ای: '+(c.iap_configured?'تنظیم شده':'تنظیم نشده')+' (اتصال آن آزمایش نشده است).')+'</div>';
  h+=d.apps.map(function(a){
    var k=a.id;
    return '<div class="card ad mk"><h3>'+esc(a.name)+'</h3><p class="mut" dir="ltr">'+esc(a.package)+'</p>'+
      '<p>نسخه منتشرشده: <b dir="ltr">'+esc(a.live_version||"ثبت نشده")+'</b><br>نسخه در حال بررسی: <b dir="ltr">'+esc(a.review_version||"ثبت نشده")+'</b></p>'+
      '<p class="mut">آخرین ثبت: '+iso(a.updated)+'</p>'+
      '<a class="btn sec sm" target="_blank" rel="noopener noreferrer" href="'+esc(a.panel_url||d.default_panel)+'">ورود به پنل مارکت ↗</a>'+
      '<p><button class="btn sec sm" data-st="page" data-id="'+k+'">صفحه فروشگاه</button> <button class="btn sec sm" data-st="stats" data-id="'+k+'">گزارش‌ها</button></p>'+
      '<details><summary>ویرایش</summary>'+
      mkInput("mk_l_"+k,"نسخه منتشرشده",a.live_version,true)+mkInput("mk_r_"+k,"نسخه در حال بررسی",a.review_version,true)+
      mkInput("mk_u_"+k,"لینک پنل این برنامه (خالی = صفحه اصلی پنل)",a.panel_url,true)+
      '<p><button class="btn sm" data-mk="listing" data-id="'+k+'">ذخیره اطلاعات مارکت</button></p>'+
      mkInput("mk_n_"+k,"نام برنامه (در هر سه مارکت)",a.name)+mkInput("mk_p_"+k,"نام بسته (در هر سه مارکت)",a.package,true)+
      '<p><button class="btn sec sm" data-mk="edit" data-id="'+k+'">ذخیره مشخصات</button> <button class="btn sec sm" data-mk="delete" data-id="'+k+'">حذف از پنل</button></p></details></div>';
  }).join("")||'<div class="empty">هنوز برنامه‌ای ثبت نشده است</div>';
  return h+'<div class="card ad wide"><h3>ثبت دستی برنامه</h3>'+mkInput("mk_n_new","نام برنامه","")+mkInput("mk_p_new","نام بسته","",true)+
    '<p><button class="btn sm" data-mk="add">ثبت برنامه</button></p></div>';
}
$("#view").addEventListener("click",function(e){
  var b=e.target.closest&&e.target.closest("[data-mk]");if(!b||cur.indexOf("mk_")!==0)return;
  var act=b.dataset.mk,id=b.dataset.id||"new";
  var val=function(k){var el=$("#mk_"+k+"_"+id);return el?el.value:""};
  if(act==="delete"&&!confirm("این برنامه از هر سه تب پنل حذف شود؟ در خود مارکت‌ها تغییری ایجاد نمی‌شود."))return;
  var body={action:act,id:b.dataset.id};
  if(act==="listing"){body.market=mkData.market;body.live_version=val("l");body.review_version=val("r");body.panel_url=val("u")}
  if(act==="add"||act==="edit"){body.name=val("n");body.package=val("p")}
  b.disabled=true;
  fetch("/admin/api/markets",{method:"POST",headers:{"Content-Type":"application/json","X-Admin-Req":"1"},credentials:"same-origin",body:JSON.stringify(body)})
  .then(function(r){if(r.status===401){showLogin();return}return r.json().then(function(j){
    if(j.ok)return load();b.disabled=false;alert(MK_ERR[j.error]||"ذخیره نشد")})})
  .catch(function(){b.disabled=false;alert("ارتباط برقرار نشد")});
});
// ── صفحه فروشگاه و گزارش‌ها (پیش‌نویس داخل پنل)
var mkSub=null,stData=null;
var SLOTS={icon:"آیکون",feature:"تصویر شاخص",shot1:"اسکرین‌شات ۱",shot2:"اسکرین‌شات ۲",shot3:"اسکرین‌شات ۳",shot4:"اسکرین‌شات ۴",shot5:"اسکرین‌شات ۵",shot6:"اسکرین‌شات ۶",shot7:"اسکرین‌شات ۷",shot8:"اسکرین‌شات ۸"};
var ST_ERR={bad_image:"فقط PNG، JPG یا WebP تا ۷۰۰ کیلوبایت",bad_version:"شماره نسخه لازم است",bad_number:"عدد درست نیست (امتیاز از ۰ تا ۵)"};
function stHead(d){stData=d;return '<p><button class="btn sec sm" data-st="back">← بازگشت</button> <b>'+esc(d.app.name)+'</b></p>'}
function pageView(d){
  var g=d.page,imgs={};d.images.forEach(function(x){imgs[x.slot]=x.data});
  return stHead(d)+'<div class="note">پیش‌نویس داخل پنل است و در مارکت منتشر نمی‌شود.</div><div class="card ad mk">'+
    mkInput("st_title","عنوان",g.title)+mkInput("st_short","توضیح کوتاه",g.short)+
    '<label for="st_full">توضیح کامل</label><textarea id="st_full" rows="8">'+esc(g.full)+'</textarea><p><button class="btn sm" data-st="savepage">ذخیره متن</button></p></div>'+
    Object.keys(SLOTS).map(function(s){return '<div class="card ad mk"><h3>'+SLOTS[s]+'</h3>'+
      (imgs[s]?'<img alt="'+SLOTS[s]+'" src="'+esc(imgs[s])+'"><button class="btn sec sm" data-st="delimg" data-slot="'+s+'">حذف تصویر</button>':'')+
      '<input type="file" accept="image/png,image/jpeg,image/webp" data-slot="'+s+'"></div>'}).join("");
}
function statsView(d){
  var v=function(x){return x==null?"—":n(x)};
  var h=stHead(d);
  if(d.purchases)h+='<div class="card ad"><h3>خریدهای تأییدشده (خودکار، کل دوره)</h3>'+(d.purchases.map(function(x){return '<p>'+esc(x.sku)+': '+n(x.n)+'</p>'}).join("")||'<p class="mut">خریدی ثبت نشده</p>')+'</div>';
  h+='<div class="card ad"><h3>عملکرد نسخه‌ها (دستی)</h3><div class="tw"><table><tr><th>نسخه</th><th>نصب</th><th>فروش (تومان)</th><th>کرش</th><th>امتیاز</th></tr>'+
    d.stats.map(function(s){return '<tr><td dir="ltr">'+esc(s.version)+'</td><td>'+v(s.installs)+'</td><td>'+v(s.sales)+'</td><td>'+v(s.crashes)+'</td><td>'+(s.rating==null?"—":esc(s.rating))+'</td></tr>'}).join("")+'</table></div></div>';
  return h+'<div class="card ad wide"><h3>ثبت یا اصلاح آمار نسخه</h3>'+mkInput("st_version","نسخه","",true)+mkInput("st_installs","تعداد نصب","",true)+mkInput("st_sales","فروش (تومان)","",true)+mkInput("st_crashes","تعداد کرش","",true)+mkInput("st_rating","امتیاز (۰ تا ۵)","",true)+
    '<p class="mut">ثبت دوباره یک نسخه، همه مقادیر قبلی آن را جایگزین می‌کند.</p><button class="btn sm" data-st="savestats">ثبت آمار</button></div>';
}
function stPost(body){
  body.id=mkSub.id;body.market=cur.slice(3);
  fetch("/admin/api/store",{method:"POST",headers:{"Content-Type":"application/json","X-Admin-Req":"1"},credentials:"same-origin",body:JSON.stringify(body)})
  .then(function(r){if(r.status===401){showLogin();return}return r.json().then(function(j){if(j.ok)return load();alert(ST_ERR[j.error]||"ذخیره نشد")})})
  .catch(function(){alert("ارتباط برقرار نشد")});
}
$("#view").addEventListener("click",function(e){
  var b=e.target.closest&&e.target.closest("[data-st]");if(!b||cur.indexOf("mk_")!==0)return;
  var a=b.dataset.st,val=function(k){return latin($("#st_"+k).value)},raw=function(k){return $("#st_"+k).value};
  if(a==="page"||a==="stats"){mkSub={id:b.dataset.id,view:a};load()}
  else if(a==="back"){mkSub=null;load()}
  else if(a==="savepage")stPost({action:"page",title:raw("title"),short:raw("short"),full:raw("full")});
  else if(a==="savestats")stPost({action:"stats",version:val("version"),installs:val("installs"),sales:val("sales"),crashes:val("crashes"),rating:val("rating")});
  else if(a==="delimg"&&confirm("تصویر حذف شود؟"))stPost({action:"image_delete",slot:b.dataset.slot});
});
$("#view").addEventListener("change",function(e){
  var t=e.target;if(t.type!=="file"||!t.dataset.slot||cur.indexOf("mk_")!==0||!t.files[0])return;
  if(t.files[0].size>700000){alert(ST_ERR.bad_image);t.value="";return}
  var r=new FileReader();r.onload=function(){stPost({action:"image",slot:t.dataset.slot,data:r.result})};r.readAsDataURL(t.files[0]);
});
function showLogin(){$("#app").classList.add("hide");$("#login").classList.remove("hide");$("#pw").value=""}
function showApp(me){
  $("#login").classList.add("hide");$("#app").classList.remove("hide");$("#who").textContent=me.email;
  fxLoad();
  var v=(location.hash||"").slice(1);
  document.querySelectorAll(".mk-nav").forEach(function(a){a.classList.toggle("hide",!me.markets)});
  if(!me.markets&&v.indexOf("mk_")===0)v="dash";
  setView(TITLES[v]||SOON[v]?v:"dash");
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
