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
let bet=0,back=0,road=[],full=[],r=0,streaks=[],spins=[],s0=0,gaps=[],g=0,red=[0,0,0],redw=[0,0,0],gets=[];let start0=true;
for(let i=0;i<4e6;i++){const m=G.mode;if(m==='road'){bet+=100;r++;g++}else s0++;const o=spin();back+=o.pay;if(m==='rush')G.got+=o.pay;
 if(m==='road'){G.lamps+=o.lamp;if(G.lamps>=10){(start0?full:road).push(r);r=0;const c=door(true);red[c]++;redw[c]+=G.win}}
 else if(m==='boss'){if(G.turn===4){if(G.win){if(G.streak===0){gaps.push(g);g=0}const p=beat();back+=p;G.got+=p}else{const e=lose();if(e.streak){streaks.push(e.streak);spins.push(s0);gets.push(e.got);G.lamps=0;start0=true}else start0=false;s0=0}}}
 else if(G.left===0)door(false)}
const av=a=>a.reduce((x,y)=>x+y,0)/a.length;gets.sort((a,b)=>a-b);
console.log({戻り:back/bet,灯り0から扉まで:av(full),負けた後の扉まで:av(road),最初の当たりまで:av(gaps),連勝:av(streaks),十連以上:streaks.filter(x=>x>=10).length/streaks.length,当たり中の回転:av(spins),獲得平均:av(gets),中央:gets[gets.length>>1],上位1割:gets[Math.floor(gets.length*.9)],色ごとの勝率:red.map((x,i)=>redw[i]/x)})
