<template>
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
      {{outlet}}
    </main>
    <footer class="site-footer">
      <img alt="" src="/images/footer_logo.jpg" width="247" height="125" />
    </footer>
  </div>
</template>
