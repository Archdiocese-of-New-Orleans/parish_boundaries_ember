import pageTitle from 'ember-page-title/helpers/page-title';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import ParishBoundaries from '../components/parish-boundaries.gjs';
import { choices, chooseLanguage, t } from '../utils/language';

<template>
  {{pageTitle (t "title")}}

  <div class="page">
    <header class="site-header">
      {{! A plain link, so it also starts the search over. }}
      <a href="/" class="site-home" aria-label={{t "startOver"}}>
        <img
          alt={{t "archdiocese"}}
          src="/images/logo-1.jpg"
          width="349"
          height="104"
          class="site-logo"
        />
      </a>
      <nav class="site-nav">
        {{#let (choices) as |languages|}}
          {{#if languages.length}}
            <div class="languages" role="group" aria-label={{t "languages"}}>
              {{#each languages as |choice|}}
                <button
                  type="button"
                  class="language"
                  lang={{choice.code}}
                  aria-label={{choice.name}}
                  aria-current={{if choice.isCurrent "true"}}
                  {{on "click" (fn chooseLanguage choice.code)}}
                >
                  <span class="language-name">{{choice.name}}</span>
                  <span class="language-code">{{choice.code}}</span>
                </button>
              {{/each}}
            </div>
          {{/if}}
        {{/let}}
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
