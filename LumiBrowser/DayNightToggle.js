// Lucian UX/UI Prompt #447 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#447
(() => {
  const slot=document.getElementById('home-theme-switch');
  if(!slot)return;
  const root=document.documentElement;
  const darkMode=matchMedia('(prefers-color-scheme: dark)');
  const E=(tag,{class:className,...props}={},...children)=>{
    const element=document.createElement(tag);
    if(className)element.className=className;
    Object.assign(element,props);
    element.append(...children);
    return element;
  };
  function makeDayNightToggle({checked,onChange}){
    const styles=`
.u447{position:relative;display:grid;justify-items:start;
  --ux-accent:var(--accent2,var(--accent));--ux-ease:cubic-bezier(.2,.8,.2,1);--ux-spring:cubic-bezier(.34,1.45,.64,1)}
.u447 .u447-b{position:relative;display:block;width:104px;height:44px;padding:0;border:0;border-radius:22px;overflow:hidden;isolation:isolate;background:#4FA8F7;box-shadow:inset 0 3px 7px rgba(0,0,0,.28),inset 0 -1px 2px rgba(255,255,255,.25),0 0 0 1px rgba(0,0,0,.06),0 10px 24px -14px rgba(20,40,90,.55);transition:transform .45s var(--ux-spring)}
.u447 .u447-b:active{transform:scale(.97)}
.u447 .u447-b:focus-visible{outline:2px solid var(--ux-accent);outline-offset:4px}
.u447 .u447-art{position:absolute;left:0;top:0;width:176px;height:74px;transform:scale(.595);transform-origin:top left;pointer-events:none}
.u447 .u447-art>*{position:absolute;pointer-events:none}
.u447 .u447-sky{inset:0;background:linear-gradient(180deg,#3E97EC,#86C8FF);transition:opacity .6s}
.u447 .u447-ngt{inset:0;opacity:0;background:linear-gradient(180deg,#151840,#2C3170);transition:opacity .6s}
.u447 .u447-halo{left:6px;top:6px;width:62px;height:62px;transition:transform .75s var(--ux-spring)}
.u447 .u447-halo i{position:absolute;left:50%;top:50%;border-radius:50%;background:rgba(255,255,255,.12);transform:translate(-50%,-50%)}
.u447 .u447-halo i:nth-child(1){width:96px;height:96px}
.u447 .u447-halo i:nth-child(2){width:132px;height:132px;background:rgba(255,255,255,.09)}
.u447 .u447-halo i:nth-child(3){width:170px;height:170px;background:rgba(255,255,255,.06)}
.u447 .u447-cl{right:-14px;bottom:-16px;width:136px;height:68px;transition:transform .6s var(--ux-ease) .05s}
.u447 .u447-cl g{animation:u447-drift 7s ease-in-out infinite alternate}
.u447 .u447-cl g+g{animation-duration:5.5s}
@keyframes u447-drift{to{transform:translateX(-5px)}}
.u447 .u447-sr{left:16px;top:8px;width:90px;height:58px;opacity:0;transform:translateY(-36px);transition:transform .6s var(--ux-ease),opacity .4s}
.u447 .u447-sr path,.u447 .u447-sr circle{fill:#FFFFFF;transform-box:fill-box;transform-origin:center;animation:u447-tw 2.4s ease-in-out infinite}
.u447 .u447-sr :nth-child(2n){animation-delay:-.8s}
.u447 .u447-sr :nth-child(3n){animation-delay:-1.6s}
@keyframes u447-tw{50%{opacity:.45;transform:scale(.7)}}
.u447 .u447-th{left:6px;top:6px;width:62px;height:62px;border-radius:50%;background:radial-gradient(circle at 35% 30%,#FFE27A,#FFC21F 60%,#F2A900);box-shadow:0 4px 8px rgba(0,0,0,.28),inset -3px -4px 6px rgba(190,110,0,.35),inset 3px 3px 5px rgba(255,255,255,.45);transition:transform .75s var(--ux-spring)}
.u447 .u447-th::before{content:"";position:absolute;inset:0;border-radius:50%;background:radial-gradient(circle at 35% 30%,#F4F3FA,#D6D3E6 65%,#B9B5CF);box-shadow:inset -3px -4px 6px rgba(70,64,110,.35),inset 3px 3px 5px rgba(255,255,255,.6);opacity:0;transition:opacity .45s .1s}
.u447 .u447-th svg{position:absolute;inset:0;width:62px;height:62px}
.u447 .u447-th circle{fill:#A9A4C4;opacity:0;transform-box:fill-box;transform-origin:center;transform:scale(0);transition:opacity .3s,transform .5s var(--ux-spring)}
.u447 .u447-th circle:nth-child(2){transition-delay:.06s}
.u447 .u447-th circle:nth-child(3){transition-delay:.12s}
.u447 .u447-b[aria-checked="true"] .u447-ngt{opacity:1}
.u447 .u447-b[aria-checked="true"] .u447-halo{transform:translateX(102px)}
.u447 .u447-b[aria-checked="true"] .u447-th{transform:translateX(102px) rotate(200deg)}
.u447 .u447-b[aria-checked="true"] .u447-th::before{opacity:1}
.u447 .u447-b[aria-checked="true"] .u447-th circle{opacity:1;transform:none;transition-delay:.25s}
.u447 .u447-b[aria-checked="true"] .u447-cl{transform:translateY(56px);transition-delay:0s}
.u447 .u447-b[aria-checked="true"] .u447-sr{opacity:1;transform:none;transition-delay:.15s}
@media(prefers-reduced-motion:reduce){
  .u447 .u447-b,.u447 .u447-b *,.u447 .u447-b *::before{animation:none!important;transition:none!important}
  .u447 .u447-b:active{transform:none}
}
`;
    const svgNode=(tag,attributes,children=[])=>{
      const node=document.createElementNS('http://www.w3.org/2000/svg',tag);
      for(const [name,value] of Object.entries(attributes))node.setAttribute(name,value);
      node.append(...children);
      return node;
    };
    const circle=([cx,cy,r])=>svgNode('circle',{cx,cy,r});
    const stars=svgNode('svg',{class:'u447-sr',viewBox:'0 0 90 58','aria-hidden':'true'},[
      ...[
        'M14 9Q14 14 19 14Q14 14 14 19Q14 14 9 14Q14 14 14 9Z',
        'M42 6Q42 10 46 10Q42 10 42 14Q42 10 38 10Q42 10 42 6Z',
        'M28 31Q28 35 32 35Q28 35 28 39Q28 35 24 35Q28 35 28 31Z',
        'M60 23Q60 26 63 26Q60 26 60 29Q60 26 57 26Q60 26 60 23Z'
      ].map(d=>svgNode('path',{d})),
      ...[[7,31,1.3],[50,42,1.1],[68,10,1.3],[36,51,1],[76,38,1]].map(circle)
    ]);
    const clouds=svgNode('svg',{class:'u447-cl',viewBox:'0 0 136 68','aria-hidden':'true'},[
      svgNode('g',{fill:'#CFE7FF'},[[34,46,18],[58,36,20],[86,40,18],[110,28,21],[132,40,18]].map(circle)),
      svgNode('g',{fill:'#FFFFFF'},[[22,60,16],[46,52,18],[74,56,18],[98,46,19],[124,54,19]].map(circle))
    ]);
    const craters=svgNode('svg',{viewBox:'0 0 62 62','aria-hidden':'true'},[[22,24,6.5],[40,38,8],[39,18,3.6]].map(circle));
    const button=E('button',{class:'u447-b',type:'button'});
    button.setAttribute('role','switch');
    button.setAttribute('aria-label','Chế độ tối');
    const setChecked=value=>button.setAttribute('aria-checked',String(value));
    setChecked(checked);
    button.addEventListener('click',()=>{
      onChange(button.getAttribute('aria-checked')!=='true');
    });
    button.append(E('span',{class:'u447-art',ariaHidden:'true'},
      E('span',{class:'u447-sky'}),E('span',{class:'u447-ngt'}),stars,
      E('span',{class:'u447-halo'},E('i'),E('i'),E('i')),clouds,E('span',{class:'u447-th'},craters)));
    return {
      element:E('div',{class:'u447'},E('style',{textContent:styles}),button),
      setChecked
    };
  }
  const toggle=makeDayNightToggle({checked:false,onChange:dark=>{
    location.assign(dark?'lumihome://appearance/midnight':'lumihome://appearance/sunset');
  }});
  slot.attachShadow({mode:'closed'}).append(toggle.element);
  function sync(){
    const choice=root.dataset.lumiTheme||'auto';
    const dark=choice==='midnight'||choice==='dark'||(choice==='auto'&&darkMode.matches);
    root.dataset.lumiAppearance=dark?'dark':'light';
    toggle.setChecked(dark);
  }
  new MutationObserver(sync).observe(root,{attributes:true,attributeFilter:['data-lumi-theme']});
  darkMode.addEventListener('change',sync);
  sync();
})();
