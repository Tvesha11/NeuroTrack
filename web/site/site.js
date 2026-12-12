// Small progressive enhancements shared by the website's static pages.
// Everything on the pages works without it.
(function () {
  'use strict';

  // "On this page": open beside the text on wide screens, folded above it on phones.
  var toc = document.querySelector('.toc details');
  if (toc && window.matchMedia('(max-width: 960px)').matches) toc.removeAttribute('open');

  // Highlight the section being read.
  var links = Array.prototype.slice.call(document.querySelectorAll('.toc a[href^="#"]'));
  if (!links.length || !('IntersectionObserver' in window)) return;
  var byId = {};
  links.forEach(function (a) { byId[a.getAttribute('href').slice(1)] = a; });
  var visible = {};
  var observer = new IntersectionObserver(function (entries) {
    entries.forEach(function (e) { visible[e.target.id] = e.isIntersecting; });
    var current = null;
    for (var i = 0; i < links.length; i++) {
      var id = links[i].getAttribute('href').slice(1);
      if (visible[id]) { current = id; break; }
    }
    if (!current) return;
    links.forEach(function (a) { a.classList.remove('active'); a.removeAttribute('aria-current'); });
    byId[current].classList.add('active');
    byId[current].setAttribute('aria-current', 'location');
  }, { rootMargin: '-80px 0px -55% 0px' });
  Object.keys(byId).forEach(function (id) {
    var el = document.getElementById(id);
    if (el) observer.observe(el);
  });

  // Folding the list after following a link on a phone keeps the text in view.
  links.forEach(function (a) {
    a.addEventListener('click', function () {
      if (toc && window.matchMedia('(max-width: 960px)').matches) toc.removeAttribute('open');
    });
  });
})();
