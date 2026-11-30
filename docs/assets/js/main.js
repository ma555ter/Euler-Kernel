document.addEventListener('DOMContentLoaded', async () => {
  const headerEl = document.getElementById('site-header');
  const footerEl = document.getElementById('site-footer');

  if (headerEl) {
    try {
      const res = await fetch('/partials/header.html');
      headerEl.innerHTML = await res.text();
      const path = window.location.pathname;
      headerEl.querySelectorAll('a').forEach(a => {
        if (a.getAttribute('href') === path) a.classList.add('active');
      });
    } catch (e) {
      console.error('Header load failed:', e);
    }
  }
  if (footerEl) {
    try {
      const res = await fetch('/partials/footer.html');
      footerEl.innerHTML = await res.text();
    } catch (e) {
      console.error('Footer load failed:', e);
    }
  }
});
