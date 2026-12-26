import pageTitle from 'ember-page-title/helpers/page-title';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import ParishBoundaries from '../components/parish-boundaries.gjs';
import { choices, chooseLanguage, t } from '../utils/language';

<template>
  {{pageTitle (t "title")}}

  <div class="page">
    <header class="site-header">
      <a href="https://nolacatholic.org/">
        <img
          alt={{t "archdiocese"}}
          src="/images/logo-1.jpg"
          width="349"
          height="104"
          class="site-logo"
        />
      </a>
      <nav class="site-nav">
        {{#each (choices) as |choice|}}
          <button
            type="button"
            class="language"
            lang={{choice.code}}
            aria-current={{if choice.isCurrent "true"}}
            {{on "click" (fn chooseLanguage choice.code)}}
          >{{choice.name}}</button>
        {{/each}}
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
