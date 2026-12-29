const rnd=Math.random,pick=a=>a[Math.floor(rnd()*a.length)];
const G={cash:10000,mode:'road',n:0,lamps:0,herd:0,hush:0,streak:0,got:0,left:0,turn:0,win:false,back:false};
const BASE=['sword','flask','crown','bone','shield'];
function mix(){let a;do a=[pick(BASE),pick(BASE),pick(BASE)];while(a[0]===a[1]&&a[1]===a[2]);return a}
const rate=()=>G.streak>=10?3:G.streak>=5?2:G.streak>=3?1.5:1;
function spin(){
 if(G.mode==='road'){
  G.cash-=100;G.n++;const o={s:mix(),pay:0,lamp:0,ev:'walk'};
  if(G.herd>0)G.herd--;let quiet=G.hush>0;if(quiet)G.hush--;
  if(rnd()<1/300||quiet&&G.hush===0&&rnd()<.3){o.s=['crown','crown','sword'];o.ev='rare';o.lamp=10-G.lamps}
  else if(rnd()<.08){o.s=['flask','flask','flask'];o.pay=200;o.ev='chest'}
  else if(rnd()<(G.herd?.5:Math.min(.3,.08+.0024*G.n))){o.lamp=1;o.s[Math.floor(rnd()*3)]='flame';if(rnd()<.12){o.s=['flame','flame',pick(BASE)];o.lamp=2}o.ev=G.herd?'herd':'lamp'}
  else if(!G.herd&&!G.hush&&!quiet){const e=rnd();if(e<.02){G.herd=5;o.ev='herdin'}else if(e<.03){o.ev='room';o.s=['flame','flame','flame'];o.lamp=3}else if(e<.05){G.hush=3;o.ev='hushin'}else if(e<.3)o.ev='foe'}
  else if(G.herd)o.ev='herd';else if(G.hush)o.ev='hush';
  o.lamp=Math.min(o.lamp,10-G.lamps);return o}
 if(G.mode==='boss'){
  G.turn++;if(G.turn<4){const good=rnd()<(G.win?.7:.4);const k=good?pick(['sword','sword','shield']):'bone';return{s:[k,k,k],ev:k==='sword'?'hit':k==='shield'?'guard':'hurt',pay:0,lamp:0}}
  return{s:['sword','sword',G.win&&!G.back?'sword':'shield'],ev:'last',pay:0,lamp:0}}
 G.left--;const big=rnd()<.18;let pay=Math.round((big?75:14)*rate());
 return{s:big?['crown','crown','crown']:pick([['sword','sword','flask'],['flask','sword','sword'],['sword','crown','sword'],['sword','flask','sword']]),ev:big?'big':'run',pay,lamp:0}}
function door(first){G.mode='boss';G.turn=0;G.win=rnd()<(first?.5:.8);G.back=G.win&&rnd()<.35;
 const r=rnd();return G.win?(r<.12?0:r<.42?1:2):(r<.45?0:r<.85?1:2)}
function beat(){G.streak++;const pay=Math.round(200*rate());G.mode='rush';G.left=20;return pay}
function lose(){const o={streak:G.streak,got:G.got};G.mode='road';G.n=0;G.herd=G.hush=0;G.lamps=5;G.streak=0;G.got=0;return o}
function sess(bet,start,maxSpins){Object.assign(G,{cash:start,mode:'road',n:0,lamps:0,herd:0,hush:0,streak:0,got:0,left:0,turn:0});let k=0,cash=start;const f=bet/100;
 while(true){if(G.mode==='road'&&(cash<bet||k>=maxSpins))return[cash<bet,cash,k];const m=G.mode;if(m==='road'){k++;cash-=bet}const o=spin();cash+=o.pay*f;
 if(m==='road'){G.lamps+=o.lamp;if(G.lamps>=10)door(true)}else if(m==='boss'){if(G.turn===4){if(G.win)cash+=beat()*f;else lose()}}else if(G.left===0)door(false)}}
for(const mx of[100,200])for(const b of[100,300,500,1000]){let br=0,up=0,l=[],N=20000;for(let i=0;i<N;i++){const r=sess(b,10000,mx);br+=r[0];up+=r[1]>10000;l.push(r[1])}l.sort((a,c)=>a-c);console.log('道中',mx,'賭け',b,'破産',(br/N*100).toFixed(1)+'%','増えて終わる',(up/N*100).toFixed(1)+'%','中央',l[N/2|0],'上位1割',l[N*.9|0])}
