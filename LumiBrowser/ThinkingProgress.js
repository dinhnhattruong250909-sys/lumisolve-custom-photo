// Lucian UX/UI Prompt #453 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#453
function thinkingProgress(){
  const start=performance.now();
  const reduced=matchMedia('(prefers-reduced-motion: reduce)');
  const root=E('div',{class:'u453'});
  const style=E('style',{text:`
.u453{position:relative;min-width:0;flex:1 1 152px;--ux-ink:var(--fg);--ux-ink-2:var(--fg);--ux-ink-3:var(--muted);--ux-accent:var(--accent);--ux-line-2:var(--line);--ux-ease:cubic-bezier(.2,.8,.2,1)}
.u453 .u453-h{display:inline-flex;align-items:center;gap:8px;max-width:100%;min-height:40px;padding:0 3px;border:0;border-radius:11px;background:none;font-size:14px;font-weight:500;letter-spacing:-.01em;color:var(--ux-ink-2);transition:background-color .2s var(--ux-ease),color .2s var(--ux-ease)}
.u453 .u453-h:hover{background:color-mix(in srgb,var(--ux-ink) 6%,transparent);color:var(--ux-ink)}
.u453 .u453-h:focus-visible{outline:2px solid var(--ux-accent);outline-offset:1px}
.u453 .u453-ic{flex:none;width:18px;height:18px;color:var(--ux-accent);transition:color .5s var(--ux-ease)}
.u453 .u453-ic svg{display:block;width:18px;height:18px;fill:currentColor}
.u453.is-done .u453-ic{color:var(--ux-ink-3)}
.u453 .u453-tx{display:grid;min-width:0;text-align:left}
.u453 .u453-tx>span{grid-area:1/1;white-space:normal;overflow-wrap:anywhere;transition:opacity .4s var(--ux-ease),transform .5s var(--ux-ease),filter .4s var(--ux-ease)}
.u453 .u453-a{color:var(--ux-ink-3);background:linear-gradient(100deg,var(--ux-ink-3) 0 36%,var(--ux-ink) 50%,var(--ux-ink-3) 64% 100%);background-size:280% 100%;background-position:100% 0;-webkit-background-clip:text;background-clip:text;-webkit-text-fill-color:transparent;animation:u453-sh 1.9s cubic-bezier(.45,0,.55,1) infinite}
@keyframes u453-sh{to{background-position:0 0}}
.u453 .u453-b{opacity:0;transform:translateY(7px);filter:blur(3px)}
.u453.is-done .u453-a{opacity:0;transform:translateY(-7px);filter:blur(3px);animation:none;position:absolute}
.u453.is-done .u453-b{opacity:1;transform:none;filter:none}
.u453 .u453-cv{flex:none;width:15px;height:15px;margin-left:-2px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round;opacity:.75;transition:transform .45s cubic-bezier(.3,1.5,.5,1)}
.u453 .u453-h[aria-expanded=true] .u453-cv{transform:rotate(90deg)}
.u453 .u453-pn{display:grid;grid-template-rows:0fr;transition:grid-template-rows .5s cubic-bezier(.3,.9,.3,1)}
.u453 .u453-h[aria-expanded=true]+.u453-pn{grid-template-rows:1fr}
.u453 .u453-in{min-height:0;overflow:hidden}
.u453 .u453-ls{max-height:min(16vh,112px);overflow:auto;margin:6px 0 2px 8px;padding:1px 0 1px 17px;border-left:1.5px solid var(--ux-line-2);opacity:0;transform:translateY(-4px);transition:opacity .3s var(--ux-ease),transform .45s var(--ux-ease)}
.u453 .u453-h[aria-expanded=true]+.u453-pn .u453-ls{opacity:1;transform:none;transition-delay:.06s}
.u453 .u453-ln{margin:0;display:grid;grid-template-rows:0fr;opacity:0;transform:translateY(5px);filter:blur(3px);transition:grid-template-rows .45s var(--ux-ease),opacity .45s var(--ux-ease) .08s,transform .55s cubic-bezier(.3,1.4,.5,1) .08s,filter .45s var(--ux-ease) .08s}
.u453 .u453-ln.is-on{grid-template-rows:1fr;opacity:1;transform:none;filter:none}
.u453 .u453-ln>span{min-height:0;overflow:hidden}
.u453 .u453-ln>span>span{display:block;padding:3px 0;font-size:13.5px;line-height:20px;color:var(--ux-ink-2);transition:color .5s var(--ux-ease)}
.u453.is-done .u453-ln>span>span{color:var(--ux-ink-3)}
.u453 .u453-live{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap}
@media(prefers-reduced-motion:reduce){.u453 *{animation:none!important;transition:none!important}}
`});
  function icon(path,cls){
    const svg=document.createElementNS('http://www.w3.org/2000/svg','svg');
    const shape=document.createElementNS(svg.namespaceURI,'path');
    svg.setAttribute('viewBox','0 0 24 24');
    svg.setAttribute('aria-hidden','true');
    if(cls)svg.setAttribute('class',cls);
    shape.setAttribute('d',path);
    svg.append(shape);
    return svg;
  }
  const star=icon('M12 1.6c.8 5.3 5.1 9.6 10.4 10.4-5.3.8-9.6 5.1-10.4 10.4C11.2 17.1 6.9 12.8 1.6 12 6.9 11.2 11.2 6.9 12 1.6Z');
  const current=E('span',{class:'u453-a progress-text'});
  const done=E('span',{class:'u453-b'});
  done.setAttribute('aria-hidden','true');
  const button=E('button',{type:'button',class:'u453-h'},E('span',{class:'u453-ic'},star),
    E('span',{class:'u453-tx'},current,done),icon('m9.5 6 6 6-6 6','u453-cv'));
  const list=E('div',{class:'u453-ls'});
  const panel=E('div',{class:'u453-pn',id:'u453'+Math.random().toString(36).slice(2)},E('div',{class:'u453-in'},list));
  const live=E('span',{class:'u453-live',role:'status'});
  root.append(style,E('div',{class:'u453-w'},button,panel),live);
  button.setAttribute('aria-controls',panel.id);
  function expand(open){
    button.setAttribute('aria-expanded',String(open));
    panel.setAttribute('aria-hidden',String(!open));
    list.tabIndex=open?0:-1;
  }
  expand(false);
  button.onclick=()=>expand(button.getAttribute('aria-expanded')!=='true');
  root.onkeydown=e=>{
    if(e.key==='Escape'&&button.getAttribute('aria-expanded')==='true'){
      e.stopPropagation();e.preventDefault();expand(false);button.focus();
    }
  };
  let spin;
  function motion(){
    spin?.cancel();
    if(!reduced.matches&&star.animate)spin=star.animate(['rotate(0deg) scale(1)','rotate(180deg) scale(.78)','rotate(360deg) scale(1)'].map(transform=>({transform})),{duration:2400,iterations:Infinity});
  }
  motion();
  reduced.addEventListener('change',motion);
  function update(text){
    if(current.textContent===text)return;
    current.textContent=live.textContent=text;
    if(/giây…$/.test(text)&&list.lastChild?.textContent.endsWith('giây…')){
      list.lastChild.firstChild.firstChild.textContent=text;
      return;
    }
    const row=E('p',{class:'u453-ln'},E('span',{},E('span',{text})));
    list.append(row);
    if(list.childElementCount>60)list.firstChild.remove();
    if(reduced.matches)row.classList.add('is-on');
    else requestAnimationFrame(()=>requestAnimationFrame(()=>row.classList.add('is-on')));
  }
  function finish(label){
    reduced.removeEventListener('change',motion);
    expand(false);
    done.textContent=live.textContent=label+' · '+Math.round((performance.now()-start)/100)/10+' giây';
    current.setAttribute('aria-hidden','true');
    done.removeAttribute('aria-hidden');
    root.classList.add('is-done');
    if(spin&&!reduced.matches){
      const p=((spin.currentTime||0)%2400)/2400,deg=p*360,scale=p<.5?1-.44*p:.78+.44*(p-.5);
      spin.cancel();
      star.animate([{transform:'rotate('+deg+'deg) scale('+scale+')'},{transform:'rotate('+(Math.ceil((deg+25)/90)*90)+'deg) scale(1)'}],
        {duration:750,easing:'cubic-bezier(.3,1.45,.5,1)',fill:'forwards'});
    }
  }
  return {root,update,finish};
}
