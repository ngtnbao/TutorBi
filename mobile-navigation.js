(function(){
  const sidebar=document.querySelector('.sidebar');
  const header=document.querySelector('.topbar');
  if(!sidebar||!header)return;
  const toggle=document.createElement('button');
  toggle.type='button';
  toggle.className='mobile-nav-toggle';
  toggle.setAttribute('aria-label','Open navigation');
  toggle.setAttribute('aria-expanded','false');
  toggle.innerHTML='<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" aria-hidden="true"><path d="M4 6h16M4 12h16M4 18h16"/></svg>';
  header.insertBefore(toggle,header.firstChild);
  const closeButton=document.createElement('button');
  closeButton.type='button';closeButton.className='mobile-nav-close';closeButton.setAttribute('aria-label','Close navigation');closeButton.textContent='×';sidebar.insertBefore(closeButton,sidebar.firstChild);
  const backdrop=document.createElement('div');
  backdrop.className='mobile-nav-backdrop';
  backdrop.hidden=true;
  document.body.append(backdrop);
  function close(){document.body.classList.remove('mobile-nav-open');toggle.setAttribute('aria-expanded','false');toggle.setAttribute('aria-label','Open navigation');backdrop.hidden=true}
  toggle.addEventListener('click',()=>{const open=!document.body.classList.contains('mobile-nav-open');document.body.classList.toggle('mobile-nav-open',open);toggle.setAttribute('aria-expanded',String(open));toggle.setAttribute('aria-label',open?'Close navigation':'Open navigation');backdrop.hidden=!open});
  backdrop.addEventListener('click',close);closeButton.addEventListener('click',close);
  sidebar.addEventListener('click',event=>{if(event.target.closest('a,button'))close()});
  document.addEventListener('keydown',event=>{if(event.key==='Escape')close()});
  window.addEventListener('resize',()=>{if(window.innerWidth>750)close()});
})();
