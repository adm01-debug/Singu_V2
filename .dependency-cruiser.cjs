/** @type {import('dependency-cruiser').IConfiguration} */
module.exports = {
  forbidden: [
    {
      // Ciclo estatico real (o gate segue bloqueante). A excecao cobre o unico
      // padrao legitimo: o analisador trata `import()` dinamico como estatico, e
      // PrefetchLink -> pages -> AppLayout -> AppSidebar -> PrefetchLink so fecha
      // por causa do import() de rota (code split/prefetch). Ciclo entre modulos
      // fora de src/pages continua sendo erro.
      name: 'no-circular',
      severity: 'error',
      comment: 'Circular dependency sem import() dinamico de rota/pagina no caminho.',
      from: {},
      to: { circular: true, viaOnly: { pathNot: '^(src/pages|\\./pages|@/pages)/' } }
    },
    {
      name: 'no-orphans',
      severity: 'warn',
      comment: 'This module has no incoming or outgoing dependencies.',
      from: { orphan: true },
      to: {}
    }
  ],
  options: {
    doNotFollow: {
      path: 'node_modules'
    },
    tsConfig: {
      // tsconfig.json é só o solution file ("files": []): os `paths` do alias
      // @/* vivem em tsconfig.app.json. Apontando para o solution file, todo
      // import "@/..." resolvia para um caminho sem `src/`, o grafo se partia em
      // dois e o gate de ciclos/órfãos media um projeto que não existe.
      fileName: 'tsconfig.app.json'
    },
    enhancedResolveOptions: {
      exportsFields: ["exports"],
      conditionNames: ["import", "require", "node", "default"]
    },
    reporterOptions: {
      dot: {
        collapsePattern: 'node_modules/[^/]+'
      }
    }
  }
};