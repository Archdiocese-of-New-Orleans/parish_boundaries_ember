import pageTitle from 'ember-page-title/helpers/page-title';
import ParishBoundaries from '../components/parish-boundaries.gjs';

<template>
  {{pageTitle "Find Your Catholic Parish | Archdiocese of New Orleans"}}

  <div class="page">
    <header class="site-header">
      <a href="https://nolacatholic.org/">
        <img
          alt="Archdiocese of New Orleans"
          src="/images/logo-1.jpg"
          width="349"
          height="104"
          class="site-logo"
        />
      </a>
      <nav class="site-nav">
        <a href="https://nolacatholic.org">NOLA Catholic</a>
      </nav>
    </header>
    <main class="site-main">
      {{! Here and not in a route, so the map stays put when the address changes
          to /parish/… and back. }}
      <ParishBoundaries />
    </main>
    <footer class="site-footer">
      <img alt="" src="/images/footer_logo.jpg" width="247" height="125" />
    </footer>
  </div>
</template>
