//! `CorpusRuntime`: compiling suites of apps and running them.
//!
//! A selection of pure tests is compiled lean (`compile_suites_with`, `Roots::lean`) and run again on
//! a compile that leaves less out when a test met what was left out (`narrowing.rs`). Entry points:
//! `run_suites_with`, `compile_suites`, `run_compiled`.
use super::carry_after::After;
use super::narrowing::{Met, Narrowing};
use super::*;
use crate::events::Phase;

impl CorpusRuntime {
    pub fn run(apps: Vec<al_sema::workspace::AppSource>, symbols: &BTreeSet<String>) -> CorpusRuntime {
        Self::run_with_manifests(apps, &[], symbols)
    }

    /// `manifests[i]` belongs to `apps[i]`: the publisher and version `ModuleInfo` reports.
    pub fn run_with_manifests(
        apps: Vec<al_sema::workspace::AppSource>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
    ) -> CorpusRuntime {
        Self::run_with_dotnet(apps, manifests, symbols, al_vm::dotnet::DotNetConfig::default())
    }

    /// [`run_with_manifests`](Self::run_with_manifests) with a `DotNet` host (ADR-014); the
    /// default has none.
    pub fn run_with_dotnet(
        apps: Vec<al_sema::workspace::AppSource>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        dotnet: al_vm::dotnet::DotNetConfig,
    ) -> CorpusRuntime {
        Self::run_for(apps, manifests, symbols, None, dotnet)
    }

    /// Runs for a target: builtins newer than the target's runtime are refused and version gates
    /// follow it (ADR-015). Without a target, the newest catalog and behaviour are used.
    pub fn run_for(
        apps: Vec<al_sema::workspace::AppSource>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
    ) -> CorpusRuntime {
        let kinds = vec![al_sema::AppKind::Workspace; apps.len()];
        Self::run_for_apps(apps, kinds, manifests, symbols, target, dotnet)
    }

    /// [`run_for`](Self::run_for) with the kind of each app. Dependency apps are compiled but no
    /// test is run in them (ADR-013 decision 4).
    pub fn run_for_apps(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
    ) -> CorpusRuntime {
        Self::run_suites(
            apps,
            kinds,
            manifests,
            symbols,
            target,
            dotnet,
            &[SuiteRun::everything()],
        )
    }

    /// [`run_for_apps`](Self::run_for_apps) for several runs over the same compiled apps: they
    /// share one compile and one install baseline, and each test codeunit of a run is an isolation
    /// unit on a session of its own (`isolation.rs`).
    pub fn run_suites(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
    ) -> CorpusRuntime {
        Self::run_suites_with(
            apps,
            kinds,
            manifests,
            symbols,
            target,
            dotnet,
            suites,
            &RunOptions::default(),
        )
    }

    /// [`run_suites`](Self::run_suites) with a test selection and tracing (`RunOptions`).
    #[allow(clippy::too_many_arguments)]
    pub fn run_suites_with(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
    ) -> CorpusRuntime {
        Self::try_run_suites_with(apps, kinds, manifests, symbols, target, dotnet, suites, opts)
            .expect("a run without `require` does not fail to start")
    }

    /// [`run_suites_with`](Self::run_suites_with), which says why a run could not start: the
    /// compile cache is required (`CompileCache::require`) and has no usable entry.
    #[allow(clippy::too_many_arguments)]
    pub fn try_run_suites_with(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
    ) -> Result<CorpusRuntime, String> {
        Self::try_run_suites_inner(apps, kinds, manifests, symbols, target, dotnet, suites, opts, Grow::Off)
            .map(|(rt, _)| rt)
    }

    /// [`try_run_suites_with`](Self::try_run_suites_with) that also gives back its compile, when it can be grown, for a
    /// later run of the same process that adds apps to it ([`try_run_suites_grown`](Self::try_run_suites_grown), ADR-063).
    /// `shared` names the apps (indexes into `apps`) the later run also has: the compile kept is cut back to them.
    #[allow(clippy::too_many_arguments)]
    pub fn try_run_suites_growable(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
        shared: &[usize],
    ) -> Result<(CorpusRuntime, Option<KeptCompile>), String> {
        let grow = Grow::Keep(shared.to_vec());
        Self::try_run_suites_inner(apps, kinds, manifests, symbols, target, dotnet, suites, opts, grow)
    }

    /// [`try_run_suites_with`](Self::try_run_suites_with) on the compile `kept` grown by the apps of `apps` it does not
    /// have (ADR-063): `apps` holds the kept compile's apps too, which are not compiled again. The run has an engine, a
    /// store, an install baseline and sessions of its own. When the kept compile does not fit `apps` (an app differs, or
    /// an app it has would see a new one), the run compiles all of `apps` from source and says why on stderr. With
    /// `keep`, the grown compile is given back, cut back to `kept`'s apps, for a later pass that grows it again.
    #[allow(clippy::too_many_arguments)]
    pub fn try_run_suites_grown(
        kept: KeptCompile,
        keep: bool,
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
    ) -> Result<(CorpusRuntime, Option<KeptCompile>), String> {
        let grow = Grow::From(Box::new(kept), keep);
        Self::try_run_suites_inner(apps, kinds, manifests, symbols, target, dotnet, suites, opts, grow)
    }

    #[allow(clippy::too_many_arguments)]
    fn try_run_suites_inner(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
        mut grow: Grow,
    ) -> Result<(CorpusRuntime, Option<KeptCompile>), String> {
        // A lean compile leaves workspace objects out: `--affected` needs the hash of each. A run with effects outside it
        // is never redone, so it compiles as the full run does (`narrowing.rs`).
        let live = Narrowing::live_effects(opts);
        let lean = !opts.object_hashes && !live;
        let first_opts = if live {
            Narrowing::Full.compile_options(opts)
        } else {
            std::borrow::Cow::Borrowed(opts)
        };
        // A hard memory limit may stop the compile (`compile_halt.rs`): the run ends there.
        let compiled = match Self::compile_within_limit(
            apps,
            kinds,
            manifests,
            symbols,
            target,
            suites,
            &first_opts,
            lean,
            &mut grow,
        )? {
            Ok(c) => c,
            Err(stopped) => return Ok((stopped, None)),
        };
        // The strict second pass and a redo on a larger compile are passes of this one run: they read its clock.
        let opts = &*opts.with_run_clock();
        let rt = Self::run_then_strict(&compiled, target, dotnet.clone(), opts);
        // A compile for a selection left things out. A run that met one of their routines was compiled for less than it
        // needs: the apps are compiled with less left out and the tests run again, up to the full run's compile.
        let (mut compiled, rt) = match super::narrowing::settle(
            compiled,
            rt,
            opts,
            |old, o| {
                let (apps, kinds) = old.into_apps();
                Self::compile_within_limit(
                    apps,
                    kinds,
                    manifests,
                    symbols,
                    target,
                    suites,
                    o,
                    false,
                    &mut Grow::Off,
                )
            },
            |c| Self::run_then_strict(c, target, dotnet.clone(), opts),
        )? {
            super::narrowing::Settled::Stopped(stopped) => return Ok((stopped, None)),
            super::narrowing::Settled::Ran {
                compiled,
                rt,
                redone: true,
            } => {
                retire_at_end(*compiled, opts.process_ends_after);
                return Ok((rt, None));
            }
            super::narrowing::Settled::Ran {
                compiled,
                rt,
                redone: false,
            } => (*compiled, rt),
        };
        // The compile a later run grows (ADR-063): its workspace and what the lowering kept; the rest goes.
        if let Some(GrowKept {
            mut growable,
            mut app_symbols,
            shared,
        }) = compiled.grow_kept.take()
        {
            let Compiled { mut ws, lowered, .. } = compiled;
            // The program the run used goes with the kept compile: the later run grows it.
            let program = lowered.program.clone();
            retire(lowered);
            // The apps of this run alone leave the compile (they come last).
            retire(growable.truncate(&mut ws, shared));
            app_symbols.truncate(shared);
            let kept = KeptCompile {
                ws,
                growable,
                program,
                app_symbols,
                symbols: symbols.clone(),
                target: target.cloned(),
            };
            return Ok((rt, Some(kept)));
        }
        // The workspace and the lowered program are big: dropping them takes as long as lowering
        // a tenth of the corpus, and nothing waits for it. When the process ends right after, they are not freed.
        retire_at_end(compiled, opts.process_ends_after);
        Ok((rt, None))
    }

    /// Runs `compiled` as `opts` says, then the codeunits of `opts.strict_after` once more with `strict_order` over the
    /// same compile (its own install baseline, no second compile), whose outcomes the first run's cases take. What the
    /// second run met that the compile left out goes to the first's `met`. A first run that is itself in BC's order
    /// (`AL_STRICT_ORDER_ALL`) runs nothing again: its outcomes already follow the codeunits before each.
    fn run_then_strict(
        compiled: &Compiled,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        opts: &RunOptions,
    ) -> CorpusRuntime {
        let strict = opts
            .strict_after
            .as_ref()
            .filter(|s| !s.only.is_empty() && !opts.strict_order);
        // A run that is run again, or that may be redone on another compile, keeps its engines: the process does not end
        // after it, and engines it left unfreed would stay in memory beside the next compile.
        let redo = Narrowing::may_redo(compiled);
        let first_opts;
        let first = if (strict.is_some() || redo) && opts.process_ends_after {
            first_opts = RunOptions {
                process_ends_after: false,
                strict_after: None,
                ..opts.clone()
            };
            &first_opts
        } else {
            opts
        };
        let mut rt = Self::run_compiled(compiled, target, dotnet.clone(), first);
        if let Some(s) = strict {
            let o = RunOptions {
                strict_order: true,
                only: Some(s.only.clone()),
                strict_after: None,
                process_ends_after: opts.process_ends_after && !redo,
                ..opts.clone()
            };
            let second = Self::run_compiled(compiled, target, dotnet, &o);
            rt.met = Met::of(&rt).or(Met::of(&second));
            rt.adopt_cases(&second, &s.listed);
            rt.phases.baseline += second.phases.baseline;
            rt.phases.tests += second.phases.tests;
        }
        rt
    }

    /// A stability run (ADR-058 section 7): one compile, then one run phase per variant `perturbs` names, one after
    /// the other, each from its own install baseline over the same program. `each` is called before each variant
    /// runs, with its index. The callbacks of `opts.hooks` run for the first variant only.
    #[allow(clippy::too_many_arguments)]
    pub fn try_run_variants(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        suites: &[SuiteRun],
        opts: &RunOptions,
        perturbs: &[crate::stability::Perturb],
        mut each: impl FnMut(usize),
    ) -> Result<Vec<CorpusRuntime>, String> {
        // A complete compile: a lean one may need a second compile when a test meets what it left out.
        let compiled = match Self::compile_within_limit(
            apps,
            kinds,
            manifests,
            symbols,
            target,
            suites,
            opts,
            false,
            &mut Grow::Off,
        )? {
            Ok(c) => c,
            Err(stopped) => return Ok(vec![stopped]), // A hard memory limit stopped the compile (`compile_halt.rs`).
        };
        // The variants are passes of one run: they read its one clock, as a variant's moved clock does (ADR-058).
        let opts = &*opts.with_run_clock();
        let mut out: Vec<CorpusRuntime> = Vec::with_capacity(perturbs.len());
        // A variant whose install order is the declared one in this program (`order.installs`, ADR-082 decision 3: no two
        // partner apps change places) gives the results of the variant that keeps the declared order: it is not run again.
        let same_installs = |p: &crate::stability::Perturb| {
            let mut p = p.clone();
            if !crate::install::InstallView::changes(&compiled.lowered, p.install_order) {
                p.install_order = crate::stability::MethodOrder::Declared;
            }
            p
        };
        let ran: Vec<crate::stability::Perturb> = perturbs.iter().map(same_installs).collect();
        for (i, p) in perturbs.iter().enumerate() {
            each(i);
            if let Some(j) = (0..i).find(|&j| ran[j] == ran[i] && perturbs[j] != perturbs[i]) {
                eprintln!(
                    "stability: variant {}: order.installs cannot change an outcome in this run: no two partner apps \
                     without a dependency path change places; the results of variant {} are reused",
                    i + 1,
                    j + 1
                );
                let mut rt = out[j].clone();
                // Nothing ran: no time spent.
                let zero = std::time::Duration::ZERO;
                (rt.phases.compile, rt.phases.baseline, rt.phases.tests) = (zero, zero, zero);
                out.push(rt);
                continue;
            }
            let o = RunOptions {
                perturb: p.clone(),
                // ADR-070 decision 7: two plain runs.
                strict_order: p.in_bc_order(),
                process_ends_after: false,
                hooks: if i == 0 { opts.hooks.clone() } else { Default::default() },
                ..opts.clone()
            };
            let mut rt = Self::run_compiled(&compiled, target, dotnet.clone(), &o);
            if i > 0 {
                // The compile counts once, for the base variant.
                rt.phases.compile = std::time::Duration::ZERO;
            }
            out.push(rt);
        }
        retire_at_end(compiled, opts.process_ends_after);
        Ok(out)
    }

    /// The compile phase of a run: the workspace, the lowered program and what the run phase needs
    /// to know about it ([`run_compiled`](Self::run_compiled)). A warm server keeps this between requests.
    #[allow(clippy::too_many_arguments)]
    pub fn compile_suites(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        suites: &[SuiteRun],
        opts: &RunOptions,
    ) -> Result<Compiled, String> {
        Self::compile_suites_with(
            apps,
            kinds,
            manifests,
            symbols,
            target,
            suites,
            opts,
            false,
            &mut Grow::Off,
        )
        .map(|(mut c, store)| {
            // The caller goes on with the compile: a warm server keeps it, a test runs on it.
            store.go_on(&mut c);
            c
        })
    }

    /// [`compile_suites`](Self::compile_suites); with `lean`, selected tests that are free of data are compiled without
    /// the workspace objects they do not name (`al_sema::check::Roots::lean`). Only a caller that runs the tests again
    /// on a complete compile when they meet what was left out (`narrowing::Met`) may ask for it.
    #[allow(clippy::too_many_arguments)]
    pub(super) fn compile_suites_with(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        suites: &[SuiteRun],
        opts: &RunOptions,
        lean: bool,
        grow: &mut Grow,
    ) -> Result<(Compiled, super::workspace_layer::Store), String> {
        use al_sema::check::tdd_decl;
        let ranges: std::collections::BTreeMap<String, Vec<(u32, u32)>> = if opts.tdd {
            apps.iter()
                .enumerate()
                .map(|(i, a)| {
                    let r = manifests.get(i).map(|m| m.id_ranges.clone()).unwrap_or_default();
                    (a.id.clone(), r)
                })
                .collect()
        } else {
            Default::default()
        };
        let (mut compiled, mut store) =
            Self::compile_suites_once(apps, kinds, manifests, symbols, target, suites, opts, lean, grow)?;
        // `--tdd` (ADR-051 decision 10): the fields, enum values and objects the test apps need are declared in a stub
        // file of each, and the apps are compiled again (a stub table's fields are found only once it exists).
        let mut seen = Vec::new();
        for _ in 0..tdd_decl::MAX_RECOMPILES {
            if !opts.tdd || !tdd_decl::take_new(&mut seen, &compiled.lowered.tdd_needs) {
                break;
            }
            let files = tdd_decl::stub_files(&compiled.ws, &seen, &ranges);
            let (mut apps, kinds) = compiled.into_apps();
            tdd_decl::set_stub_files(&mut apps, files);
            let (next, more) = Self::compile_suites_once(
                apps,
                kinds,
                manifests,
                symbols,
                target,
                suites,
                opts,
                lean,
                &mut Grow::Off,
            )?;
            compiled = next;
            store = store.and(more);
        }
        Ok((compiled, store))
    }

    #[allow(clippy::too_many_arguments)]
    fn compile_suites_once(
        apps: Vec<al_sema::workspace::AppSource>,
        kinds: Vec<al_sema::AppKind>,
        manifests: &[Manifest],
        symbols: &BTreeSet<String>,
        target: Option<&al_version::Target>,
        suites: &[SuiteRun],
        opts: &RunOptions,
        lean: bool,
        grow: &mut Grow,
    ) -> Result<(Compiled, super::workspace_layer::Store), String> {
        // AL_NO_BASELINE=1 leaves the install baseline out (to measure what it costs).
        let baseline_wanted =
            kinds.contains(&al_sema::AppKind::Dependency) && std::env::var_os("AL_NO_BASELINE").is_none();
        let try_skip = baseline_wanted && may_skip_baseline(suites, opts);
        let compile_started = opts.hooks.phase_starts(true, Phase::Compile { incremental: false });
        // The compile cache holds the dependency apps, which come first in the program (ADR-022).
        // The caller's order is kept in `order` (program app -> caller app) for what it gets back.
        let n_apps = apps.len();
        // A dependency app that stands on a workspace app (directly or through another dependency app)
        // cannot be cached: a layer is compiled without the workspace, so its references into the workspace
        // app would be refused as outside the workspace (al-runner issue 6044). It is compiled with the
        // workspace, after the cached dependency apps.
        let on_workspace = dependency_apps_on_workspace(&apps, &kinds);
        let grow_order = grow.order_or_off(&apps, &kinds, manifests, symbols, target);
        let cache_applies = opts.compile_cache.is_some()
            && (0..n_apps).any(|i| kinds[i] == al_sema::AppKind::Dependency && !on_workspace[i])
            && std::env::var_os("AL_EAGER_DEPENDENCIES").is_none();
        let use_cache = grow_order.is_none() && cache_applies;
        // A pass that keeps or grows a compile has its kept apps first in its program: its list (the order its apps
        // install in, ADR-082 decision 1) is the one the same pass compiled from source has (al-runner issue 11002).
        let list_of_caller: Option<Vec<usize>> =
            (grow_order.is_some() || (matches!(&*grow, Grow::Keep(_)) && !use_cache)).then(|| {
                let fresh = if cache_applies {
                    cache_order(&apps, &kinds, manifests, &on_workspace).0
                } else {
                    (0..n_apps).collect()
                };
                let mut list = vec![0; n_apps];
                for (place, &app) in fresh.iter().enumerate() {
                    list[app] = place;
                }
                list
            });
        // How many apps, from the first of the program, the compile cache holds.
        let mut n_cached = 0;
        let order: Option<Vec<usize>> = if use_cache {
            let (order, cached) = cache_order(&apps, &kinds, manifests, &on_workspace);
            n_cached = cached;
            Some(order)
        } else if grow_order.is_some() {
            grow_order
        } else if let Grow::Keep(shared) = &*grow {
            // The apps the later run also has first, so the compile can be cut back to them.
            Some(
                shared
                    .iter()
                    .copied()
                    .chain((0..n_apps).filter(|i| !shared.contains(i)))
                    .collect(),
            )
        } else {
            None
        };
        let super::cache::InProgramOrder {
            apps,
            mut kinds,
            manifests,
            suites: suites_in,
            only,
            order,
        } = super::cache::in_program_order_of(
            order,
            super::cache::Caller {
                apps,
                kinds,
                manifests,
                suites,
                only: opts.only.as_ref(),
            },
        );
        let suites = &suites_in[..];
        let manifests = &manifests[..];
        let list_position: Option<Vec<usize>> = list_of_caller.map(|list| order.iter().map(|&c| list[c]).collect());
        let dep_symbols = internals_grant::dependency_symbols(&kinds, manifests);
        let load_ws =
            |apps, kinds, lazy| internals_grant::load_workspace(apps, kinds, symbols, &dep_symbols, lazy, manifests);
        // The apps whose files hold no text yet, in program order.
        let lazy: Vec<Option<al_sema::LazySource>> =
            order.iter().map(|&i| opts.lazy.get(i).cloned().flatten()).collect();
        let identities: Vec<Option<[u8; 32]>> = lazy.iter().map(|l| l.as_ref().map(|l| l.identity)).collect();
        // What the install baseline key holds of the apps the layers do not cover (al-runner issue 7610). Only a run
        // with the compile cache keeps a baseline.
        let uncovered = use_cache.then(|| super::baseline_key::uncovered_apps(manifests, &identities, n_cached));
        let any_lazy = lazy.iter().any(Option::is_some);
        // The dependency apps' Company Triggers subscribers run in dependency installs: in selected backup companies
        // (ADR-046 amendment 9), and in a partner dependency app's install session (`baseline_roots::RootRun::run_app`).
        let backup_companies = opts.test_data.is_some()
            && match crate::host::companies() {
                al_host::Companies::One => false,
                al_host::Companies::List(companies) => companies.len() > 1,
                al_host::Companies::All => true,
            };
        let partner_dependency = kinds.iter().zip(manifests).any(|(k, m)| {
            *k == al_sema::AppKind::Dependency && !crate::install_orders::is_microsoft_publisher(&m.publisher)
        });
        let company_install_events = backup_companies || (baseline_wanted && partner_dependency);
        let fill_all = |apps: &mut Vec<al_sema::workspace::AppSource>| {
            for (a, l) in apps.iter_mut().zip(&lazy) {
                if let Some(l) = l {
                    l.fill(a);
                }
            }
        };
        let roots = al_sema::check::Roots {
            baseline: baseline_wanted,
            company_install_events,
            company_data: opts
                .company_data
                .iter()
                .flat_map(|c| c.steps())
                .map(|s| s.codeunit)
                .collect(),
            company_methods: opts
                .company_data
                .iter()
                .flat_map(|c| c.steps())
                .filter_map(|s| Some((s.codeunit, s.method?)))
                .collect(),
            only_tests: only.clone(),
            test_runners: opts.test_runner.root_ids(),
            tdd: opts.tdd,
            object_hashes: opts.object_hashes,
            app_contexts: app_contexts(&apps, &kinds, manifests, target),
            ..Default::default()
        };
        // Whether the install baseline runs, and why it does when it was weighed.
        let mut baseline = baseline_wanted;
        let mut baseline_note: Option<String> = None;
        let catalog = catalog_for(target);
        let mut apps = apps;
        // Selected tests that look free of data are compiled first the way the demand-driven path
        // does it, without the baseline's roots and without the compile cache: that touches only what
        // the tests reach (a few routines), where the cache decodes every dependency object and the
        // demand-driven compile with the baseline reaches 98,000 routines of Base Application. With `lean`
        // the workspace objects no selected test names are left out of it too (`Roots::lean`). If the rule
        // (`observe.rs`) then says the tests cannot observe the baseline, that is the compile. If it says
        // they may, the apps go on to the compile they would have had. `--require-compile-cache` (CI:
        // the measured run must be a hit) never takes this path.
        let mut compile_cache_skipped = false;
        let mut weighed = false;
        let mut compiles = 1;
        // The workspace a lean pre-check loaded and found not worth a lean compile, for the compile that follows.
        let mut preloaded: Option<(al_sema::Workspace, std::time::Duration)> = None;
        let mut compiled: Option<(al_sema::Workspace, Lowered)> = None;
        let require_cache = opts.compile_cache.as_ref().is_some_and(|c| c.require);
        let mut source_index: Option<&'static str> = None;
        // A grown compile is the complete compile of its pass (its baseline is weighed on it below).
        let growing = matches!(grow, Grow::From(..));
        let mut grow_kept = None;
        // The workspace layer of the compile cache (ADR-022 amendment 2026-11-15): a compile read from it is the compile.
        let mut layer = workspace_layer::Layer::plan(&workspace_layer::LayerInputs {
            opts,
            apps: &apps,
            kinds: &kinds,
            manifests,
            symbols,
            target,
            roots: &roots,
            n_cached,
            use_cache,
            identities: &identities,
            order: &order,
            suites,
            lean,
            try_skip,
            baseline_wanted,
            growing: !matches!(grow, Grow::Off),
        });
        let hit = layer.read(
            &mut apps,
            &mut kinds,
            manifests,
            symbols,
            target,
            n_cached,
            &lazy,
            &identities,
            &catalog,
        );
        if let Some((d, index)) = hit.as_ref().map(|h| (h.decided.clone(), h.source_index)) {
            // A read compiles nothing (and so never says the compile was made twice).
            (baseline, baseline_note, compiles) = (d.baseline, d.baseline_note, 0);
            (compile_cache_skipped, source_index) = (d.compile_cache_skipped, index);
        }
        if hit.is_none()
            && try_skip
            && !require_cache
            && !growing
            && crate::observe::text_looks_pure(&apps, &kinds, symbols, only.as_deref())
        {
            // The second round compiles the login code too (see `no_login_root` below).
            let mut login_root = false;
            loop {
                let started = std::time::Instant::now();
                let kinds_again = kinds.clone();
                // The dependency apps that were read lazily are loaded from their index when the cache folder
                // has one: no source is read or scanned. Without one the sources are read, scanned, and the
                // index is saved for the next run.
                let cc = opts.compile_cache.as_ref();
                let (ws, filled) = match (any_lazy, cc) {
                    (true, Some(cc)) => match lazy_index(cc, &apps, manifests, &lazy, &identities) {
                        Ok(deps) => {
                            source_index = Some("read");
                            (load_ws(apps, kinds, deps), false)
                        }
                        Err(key) => {
                            fill_all(&mut apps);
                            let ws = load_ws(apps, kinds, Vec::new());
                            save_index(cc, &ws, &lazy, &key);
                            source_index = Some("built");
                            (ws, true)
                        }
                    },
                    _ => {
                        fill_all(&mut apps);
                        (load_ws(apps, kinds, Vec::new()), true)
                    }
                };
                let load = started.elapsed();
                // A lean compile is tried only when the code it would compile looks free of data too: when what the
                // tests name reads a table, the demand reaches the dependency apps, the compile costs as much as the
                // complete one, and the rule says "may observe" after it. The apps then go straight to the compile
                // with the baseline; without the compile cache it starts from this load.
                if lean
                    && !only
                        .as_deref()
                        .is_none_or(|keep| crate::observe::lean_closure_looks_pure(&ws, keep))
                {
                    if use_cache {
                        let mut ws = ws;
                        apps = std::mem::take(&mut ws.apps);
                        kinds = kinds_again;
                        retire(ws);
                    } else {
                        preloaded = Some((ws, load));
                        apps = Vec::new();
                        kinds = Vec::new();
                    }
                } else {
                    // Without the baseline's roots, and without the workspace's procedures no selected test names:
                    // a helper beside the tests that touches tables must not pull the dependency apps in. Lean, also
                    // without the workspace objects no selected test names: the corpus's tables, pages, listeners and
                    // install code reach most of Base Application through the demand (98 000 of its 155 000 routines).
                    // Base Application's login code is left out first: its demand reaches most of Base Application
                    // (al-runner issue 5872), and a test sees what it does only through WorkDate. A test that reads
                    // WorkDate may observe the baseline as before (the rule counts the login code of the apps); one that
                    // calls Evaluate, which reads WorkDate for a Date, is compiled again with the login code.
                    let first_roots = al_sema::check::Roots {
                        baseline: false,
                        reach_only: true,
                        lean,
                        no_login_root: !login_root,
                        ..roots.clone()
                    };
                    let (mut ws, lowered) = al_sema::lower::compile_loaded(ws, load, &catalog, first_roots);
                    let selected = selected_tests(&lowered, suites, &only);
                    let login_left_out = !login_root && !al_sema::check::demand::login_work_date_roots(&ws).is_empty();
                    let observed = crate::observe::may_observe_baseline_with(&lowered, &selected, login_left_out);
                    if login_left_out && observed.why.is_none() && observed.evaluates {
                        apps = std::mem::take(&mut ws.apps);
                        kinds = kinds_again;
                        retire((ws, lowered));
                        compiles += 1;
                        login_root = true;
                        continue;
                    }
                    weighed = true;
                    // A run through a runner codeunit of the Test Runner app (ADR-066): the runner's code raises events
                    // whose subscribers can read anything the baseline wrote.
                    baseline_note = observed
                        .why
                        .or_else(|| super::al_runner::runner_note(opts.test_runner, &lowered));
                    baseline = baseline_note.is_some();
                    if baseline {
                        // Back to the apps as they were; a file not read yet is read when the compile that
                        // follows needs it.
                        let _ = filled;
                        apps = std::mem::take(&mut ws.apps);
                        kinds = kinds_again;
                        retire((ws, lowered));
                        compiles += 1;
                    } else {
                        compile_cache_skipped = use_cache;
                        compiled = Some((ws, lowered));
                        apps = Vec::new();
                        kinds = Vec::new();
                    }
                }
                break;
            }
        }
        let (ws, mut lowered, cache_report, layers) = match (hit, compiled) {
            (Some(h), _) => (h.ws, h.lowered, h.cache_report, h.layers),
            (None, Some((ws, lowered))) => (ws, lowered, None, None),
            (None, None) => match opts.compile_cache.as_ref().filter(|_| use_cache) {
                Some(cc) => {
                    let (ws, lowered, report, layers) = compile_with_cache(
                        cc,
                        apps,
                        n_cached,
                        kinds,
                        manifests,
                        symbols,
                        target,
                        &lazy,
                        &identities,
                        roots.clone(),
                    )?;
                    if try_skip && !weighed {
                        let selected = selected_tests(&lowered, suites, &only);
                        baseline_note = crate::observe::may_observe_baseline(&lowered, &selected);
                        baseline = baseline_note.is_some();
                    }
                    (ws, lowered, report, layers)
                }
                None => {
                    let (ws, lowered) = match std::mem::replace(grow, Grow::Off) {
                        // ADR-063: the kept compile grown by this run's other apps, which follow its apps. The kept
                        // apps' sources are not read again: the kept compile has them.
                        Grow::From(kept, keep) => {
                            let (ws, lowered, kept) = grow_from_kept(
                                *kept,
                                keep,
                                manifests,
                                std::mem::take(&mut apps),
                                &kinds,
                                &dep_symbols,
                                symbols,
                                &catalog,
                                roots.clone(),
                            )?;
                            grow_kept = kept;
                            (ws, lowered)
                        }
                        keep => {
                            let (ws, load) = match preloaded.take() {
                                Some(loaded) => loaded,
                                None => {
                                    fill_all(&mut apps);
                                    let started = std::time::Instant::now();
                                    let ws = load_ws(apps, kinds, Vec::new());
                                    (ws, started.elapsed())
                                }
                            };
                            // Without a weighed answer, weigh on the compiled program, which has the baseline's
                            // roots: the rule only looks at what the tests reach.
                            match keep {
                                Grow::Keep(shared) => {
                                    let (ws, lowered, growable) =
                                        al_sema::lower::compile_loaded_growable(ws, load, &catalog, roots.clone());
                                    grow_kept = growable.map(|growable| GrowKept {
                                        growable,
                                        app_symbols: dep_symbols.clone(),
                                        shared: shared.len(),
                                    });
                                    (ws, lowered)
                                }
                                _ => al_sema::lower::compile_loaded(ws, load, &catalog, roots.clone()),
                            }
                        }
                    };
                    if try_skip && !weighed {
                        let selected = selected_tests(&lowered, suites, &only);
                        baseline_note = crate::observe::may_observe_baseline(&lowered, &selected);
                        baseline = baseline_note.is_some();
                    }
                    (ws, lowered, None, None)
                }
            },
        };
        let source_index = source_index.or(cache_report.as_ref().and_then(|c| c.source_index));
        // A dependency file that does not parse takes every object in it out of the compile, and the
        // tests that need one are refused as "outside the workspace". Say so, once, with the first lines.
        // A file whose second parse gave another result is a defect, not a property of the file (issue 15).
        for flake in ws.parse_flakes() {
            eprintln!("parse: WARNING {flake}");
        }
        let mut unparsed = ws.lazy_parse_problems();
        // The files the cache supplies were parsed when it was built.
        if let Some(c) = &cache_report {
            unparsed.extend(c.parse_problems.iter().cloned());
            unparsed.sort();
            unparsed.dedup();
        }
        if !unparsed.is_empty() {
            eprintln!(
                "parse: {} dependency file(s) did not parse; their objects are unusable and the tests that need them are not run",
                unparsed.len()
            );
            for (_, why) in unparsed.iter().take(10) {
                eprintln!("parse: {why}");
            }
            if unparsed.len() > 10 {
                eprintln!("parse: ... {} more", unparsed.len() - 10);
            }
        }
        // Code the AL compiler rejects (must-not-compile corpus, `alcodes.rs`). Said, not acted on: the
        // run goes on, so an error found here that BC would not give shows in the output, not as a refusal. With
        // `stop_on_compile_errors` the caller prints them (`CorpusRuntime::compile_errors`) and no test runs.
        if !lowered.al_diagnostics.is_empty() && !opts.stop_on_compile_errors {
            eprintln!(
                "compile: {} error(s) the AL compiler would give for the workspace's code",
                lowered.al_diagnostics.len()
            );
            for d in lowered.al_diagnostics.iter().take(100) {
                eprintln!("compile: error {} {}: {}", d.code, d.file, d.message);
            }
        }
        if let Some(how) = std::env::var_os("AL_REACH_REPORT") {
            if how == "tests" {
                for (test, refused) in crate::reach::refused_by_test(&lowered) {
                    let n: usize = refused.iter().map(|(_, v)| v.len()).sum();
                    eprintln!("reach: {test}: {n} refused routines, {} reasons", refused.len());
                    for (reason, routines) in &refused {
                        eprintln!("reach:   {:>4}  {reason}  [{}]", routines.len(), routines.join("; "));
                    }
                }
            } else {
                eprintln!("{}", crate::reach::report(&ws, &lowered));
            }
        }
        // The workspace layer stores the program as the compile made it, before the run applies the manifests.
        let pre_apply = layer
            .wants_store()
            .then(|| (lowered.program.apps.clone(), lowered.program.sources.clone()));
        // Nothing else holds the program yet (a kept compile leaves it to the run, `al_sema::lower::Growable`), so this
        // does not copy it.
        super::apply_manifests::apply(&mut lowered.program, manifests, list_position.as_deref(), opts, &ws);
        // The source lines of an app that includes its source in the symbols (the Code Coverage `Line`).
        {
            let program = std::sync::Arc::make_mut(&mut lowered.program);
            for sf in &mut program.sources {
                let Some(app) = program.apps.get(sf.app as usize).filter(|a| a.include_source) else {
                    continue;
                };
                let _ = app;
                if let Some((_, text)) = ws
                    .apps
                    .get(sf.app as usize)
                    .and_then(|a| a.files.iter().find(|(p, _)| *p == sf.path))
                {
                    sf.lines = text.split('\n').map(|l| l.trim_end_matches('\r').to_string()).collect();
                }
            }
        }
        let opts_only = only;
        let compile_time = compile_started.elapsed();
        // (left out, all) of the workspace objects, when the compile that runs the tests is lean.
        let lean = {
            let all = lowered.dependency.iter().filter(|d| !**d).count();
            let out = lowered.left_out.iter().filter(|l| **l).count();
            (out > 0).then_some((out, all))
        };
        let mut compiled = Compiled {
            ws,
            lowered,
            cache_report,
            workspace_cache: None,
            baseline_wanted,
            baseline,
            baseline_note,
            order,
            suites: suites_in,
            opts_only,
            compile_cache_skipped,
            source_index,
            compile_time,
            lean,
            compiles,
            incr: layers.map(|layers| Incr {
                layers,
                roots,
                catalog,
                try_skip,
                symbols: symbols.clone(),
            }),
            kept: Default::default(),
            grow_kept,
            uncovered,
        };
        let store = layer.finish(&mut compiled, pre_apply);
        Ok((compiled, store))
    }

    /// The run phase: engine, install baseline, the test codeunits. Leaves `compiled` as it was, so a warm
    /// server runs it again for the next request.
    pub fn run_compiled(
        compiled: &Compiled,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        opts: &RunOptions,
    ) -> CorpusRuntime {
        Self::run_compiled_kept(compiled, target, dotnet, opts, false)
    }

    /// [`CorpusRuntime::run_compiled`]; with `keep` (a warm server, al-runner issue 5856) the engines and the install
    /// baseline of the run are kept for the next run over `compiled`, and those an earlier run kept are used.
    pub(crate) fn run_compiled_kept(
        compiled: &Compiled,
        target: Option<&al_version::Target>,
        dotnet: al_vm::dotnet::DotNetConfig,
        opts: &RunOptions,
        keep: bool,
    ) -> CorpusRuntime {
        // Declared first, so it drops last: once the run is done, what its AL code made on this thread is released.
        let _run_end = al_builtins::instance_cycles::RunEnd::new();
        // The run's clock (`RunClock`), for its sessions, its baseline key and file; begun per run, so per request of a
        // server (al-runner issue 8457), unless the caller began it for several passes of one run.
        let clock = opts.run_clock.unwrap_or_else(crate::host::RunClock::begin);
        let Compiled {
            ws,
            lowered,
            cache_report,
            workspace_cache,
            baseline_wanted,
            baseline,
            baseline_note,
            order,
            suites,
            opts_only,
            compile_cache_skipped,
            source_index,
            compile_time: compile_phase,
            lean,
            compiles,
            incr: _,
            kept: kept_engines,
            grow_kept: _,
            uncovered: _,
        } = compiled;
        let (baseline_wanted, baseline, compile_cache_skipped, source_index) =
            (*baseline_wanted, *baseline, *compile_cache_skipped, *source_index);
        let baseline_note = baseline_note.clone();
        // The selection of this request, in program order: a warm compile may reach more than the request asks for.
        let in_program_order = |v: &[(usize, u32)]| in_program_order(order, v);
        // The selection the compile was made for: a warm server's request may select less of it.
        let compiled_only = opts_only.as_deref();
        let mut opts_only = match &opts.only {
            Some(v) => Some(in_program_order(v)),
            None => opts_only.clone(),
        };
        let suites = &suites[..];
        let compile_errors = super::compile_errors(ws, lowered, order);
        // A parse error stops the run too (al-runner issue 5916; `alrunner-cli` `run.rs` says why).
        if opts.stop_on_compile_errors && !compile_errors.is_empty() {
            // A debugger answers its client's `launch` with the first error; no test runs. A parse error has no AL code.
            if let (Some(ready), Some(e)) = (&opts.debug_ready, compile_errors.first()) {
                (ready.0)(&DebugReady {
                    program: &lowered.program,
                    order,
                    first_error: Some(first_error_line(e)),
                });
            }
            return CorpusRuntime {
                outcomes: Default::default(),
                times: Default::default(),
                default_order: Default::default(),
                suites: suites.iter().map(|s| s.name.clone()).collect(),
                panics: 0,
                phases: Phases {
                    compile: *compile_phase,
                    compile_parts: lowered.timings,
                    cache: cache_report.clone(),
                    workspace_cache: workspace_cache.clone(),
                    lean: *lean,
                    compiles: *compiles,
                    ..Default::default()
                },
                details: Default::default(),
                results: Vec::new(),
                marks: Default::default(),
                coverage_statements: Vec::new(),
                impact_keys: Vec::new(),
                impact_baseline: None,
                program_apps: Vec::new(),
                tdd_stubs: lowered.program.tdd_stubs.clone(),
                compile_errors,
                entries: Vec::new(),
                met: Default::default(),
            };
        }
        let blocked: Vec<Vec<Option<String>>> = lowered
            .unsupported
            .iter()
            .map(|o| o.iter().map(|r| r.first().map(|r| r.reason().to_owned())).collect())
            .collect();
        // A debugged run is one thread, so the tests stop one at a time (ADR-048 decision 3); the memory budget may cut.
        let mut memory = super::memory::Plan::after_compile(opts, test_workers());
        let mut workers = memory.workers();
        let baseline = baseline && !memory.halted(); // A run stopped at its memory limit builds no install baseline.
        let baseline_skipped = baseline_wanted && !baseline;
        let engine_started = opts.hooks.phase_starts(true, Phase::Engine);
        let make_engine = || {
            let mut engine = Engine::with_config(
                lowered.program.clone(),
                blocked.clone(),
                target.cloned(),
                dotnet.clone(),
            );
            global_triggers_find_unavailable(&mut engine, lowered);
            if let Some(e) = Arc::get_mut(&mut engine) {
                set_run_options(e, opts);
            }
            engine
        };
        // A warm server's engines of the last request over this compile, set again for this one (al-runner issue 5856).
        let engine_key = keep.then(|| kept_engine_key(target, &dotnet, opts));
        let (reused_install, mut reused_tests) = match &engine_key {
            Some(key) => take_kept_engines(kept_engines, key, &dotnet, opts),
            None => (None, None),
        };
        let engine_kept = reused_install.is_some();
        let mut engine = reused_install.unwrap_or_else(make_engine);
        let engine_time = engine_started.elapsed();
        let compile_time = *compile_phase + engine_time;
        let started = opts.hooks.phase_starts(baseline, Phase::Baseline);
        // With several test threads the tests get a second engine once the baseline has run (below).
        // It does not depend on the baseline, so it is built beside it, on another core.
        // The baseline of an earlier run of the same program, when the compile cache is on and nothing outside the
        // program can have changed what the install code reads (`baseline_key`).
        let baseline_key = if baseline {
            // The install baseline depends on the compile, not on which of its tests a request runs: a warm server's
            // requests over one compile share it (al-runner issue 5856). In a run of one request the two are the same.
            super::baseline_key::baseline_key(compiled, compiled_only, target, &dotnet, opts, clock)
        } else {
            None
        };
        // A kept baseline is taken only when its run began at this run's instant: the rows carry it. The key holds the
        // day of this run's start, so a file this build wrote under it holds that instant; another instant makes the
        // file unusable here, and the install code runs and writes it again. The run never moves its clock to a file.
        let kept = baseline_key
            .as_ref()
            .zip(opts.compile_cache.as_ref())
            // `--rebuild-compile-cache`: the file is not read, and the run writes a new one.
            .filter(|(_, cc)| !cc.rebuild)
            // The impact index and an impact run's selection need what the install code raised and touched: the
            // baseline runs.
            .filter(|_| !opts.impact_trace && opts.narrow.is_none())
            // An entry with resource files of its own (issues 5635, 8206) takes a kept baseline too: the baseline runs
            // before any entry's texts are set, so it is the same for every entry, and whether its install code read a
            // resource file goes with it (`BaselineRun::read_resources`).
            .and_then(|((key, frame), cc)| {
                // Over test data the file holds the tables the install code wrote to; the rest is the restored database.
                let backed = |mut run: crate::baseline::BaselineRun| {
                    run.baseline = run.baseline.backed_by(&engine);
                    run
                };
                match keep {
                    // A warm server reads the file once and keeps what it holds, over the test data as far as its
                    // tests read it (al-runner issue 5856). The test data and the program must be the same.
                    true => crate::baseline_cache::read_kept(&cc.dir, key, frame, &kept_backing(&engine), backed),
                    false => crate::baseline_cache::read(&cc.dir, key).map(|(run, at)| (backed(run), at, false)),
                }
            })
            .filter(|(_, at, _)| clock.start() == Some(*at))
            .map(|(run, _, hit)| (run, hit));
        let baseline_kept = kept.as_ref().is_some_and(|(_, hit)| *hit);
        let kept = kept.map(|(run, _)| run);
        let from_cache = kept.is_some();
        let (baseline_run, mut spare_engine) = std::thread::scope(|scope| {
            let spare = (baseline && workers > 1 && reused_tests.is_none())
                .then(|| {
                    std::thread::Builder::new()
                        .stack_size(64 << 20)
                        .spawn_scoped(scope, || sibling_of(&engine, opts))
                        .ok()
                })
                .flatten();
            let run = if baseline {
                kept.or_else(|| {
                    crate::baseline::run_traced_halting(
                        &engine,
                        lowered,
                        opts.impact_trace || opts.narrow.is_some(),
                        opts.company_data.as_ref(),
                        &opts.perturb,
                        clock,
                        memory.halt_flag(),
                    )
                })
            } else {
                None
            };
            (
                run,
                spare
                    .map(|h| h.join().expect("the second engine is built"))
                    .or_else(|| reused_tests.take()),
            )
        });
        let baseline_source = match (&baseline_run, from_cache, baseline_kept) {
            (None, _, _) => None,
            (Some(_), true, true) => Some("kept"),
            (Some(_), true, false) => Some("cache"),
            (Some(_), false, _) => Some("ran"),
        };
        // The login code's runs over this baseline, read from its file, are replayed by its sessions; what they record
        // goes back to the file after the tests (`install::login_work_date`, al-runner issue 5884).
        let login_origin = baseline_run.as_ref().map(|b| {
            crate::install::keep_login_records(b.baseline.origin(), &b.login);
            (b.baseline.origin(), b.login.clone())
        });
        // Whether the install code read a resource file: the baseline says, whether it ran here or was kept (issue 8206).
        let install_read_resources = baseline_run.as_ref().is_some_and(|b| b.read_resources);
        // What .NET answers a call that may read more than its arguments (files, environment variables, the
        // machine's clock, user assemblies) is not in the key: a baseline whose code made one is not kept, and the next
        // run runs the install code again (`al_vm::dotnet::pure`).
        let install_called_dotnet = engine.dotnet_called.load(std::sync::atomic::Ordering::Relaxed);
        if let (false, false, Some(key), Some(cc), Some(run), Some(started_at)) = (
            from_cache || memory.halted(), // A baseline the memory limit stopped is not kept.
            install_called_dotnet,
            baseline_key.as_ref(),
            opts.compile_cache.as_ref(),
            baseline_run.as_ref(),
            clock.start(),
        ) {
            let (key, frame) = key;
            // The instant of this run, on the day its key holds.
            crate::baseline_cache::write(&cc.dir, key, run, started_at);
            // A warm server's next request takes the baseline as the file holds it (al-runner issue 5856).
            if keep {
                let _ = crate::baseline_cache::read_kept(&cc.dir, key, frame, &kept_backing(&engine), |mut run| {
                    run.baseline = run.baseline.backed_by(&engine);
                    run
                });
            }
        }
        // The tests run against an engine that knows which tables the install baseline could not
        // seed. The baseline itself ran before it knew; with several test threads, which each run
        // the baseline again (its data is not for sharing between threads), the engine that ran it
        // stays as it was and the tests get another.
        workers = memory.after_baseline(); // The fixed part is loaded (`memory.rs`).
        let baseline_engine = (workers > 1 && baseline_run.is_some()).then(|| engine.clone());
        let mut baseline_ids = crate::baseline::NoteFacts::default();
        let baseline_roots = baseline_run.as_ref().map(|b| (b.ran, b.total));
        if let Some(b) = &baseline_run {
            if !opts.quiet_baseline {
                if from_cache {
                    eprintln!("baseline: read from the cache of an earlier run of this program");
                }
                crate::baseline::print_notes("baseline", &b.notes, false);
                for l in b.restored_lines() {
                    eprintln!("baseline: {l}");
                }
                eprintln!(
                    "baseline: {} of {} install roots ran to their end; {} tables hold rows, {} are unseeded, {:.2} s",
                    b.ran,
                    b.total,
                    b.filled,
                    b.unseeded.len(),
                    started.elapsed().as_secs_f64()
                );
            }
            baseline_ids = crate::baseline::NoteFacts::of(&b.notes);
            if baseline_engine.is_some() {
                engine = spare_engine.take().unwrap_or_else(|| sibling_of(&engine, opts));
            }
            adopt_baseline(&mut engine, lowered, opts, b);
        }
        // A company built by a codeunit in the baseline (`company_data.rs`): when the codeunit did not run to its end, or
        // the baseline did not run, every test runs after it as a refused step (ADR-083, `run.rs`).
        let company_refusal = opts.company_data.as_ref().and_then(|c| match &baseline_run {
            Some(b) => crate::company_data::blocked(&b.notes),
            None => Some(format!(
                "{}the install baseline that runs codeunit {} \"{}\" did not run",
                crate::company_data::BLOCKED_NOTE,
                c.codeunit,
                c.name
            )),
        });
        if let Some(why) = &company_refusal {
            // A baseline that ran printed it with its notes.
            if baseline_run.is_none() || opts.quiet_baseline {
                eprintln!("baseline: {why}");
            }
            // Everything the codeunit could stop at, not only where it stopped: the routines lowering refuses that it
            // reaches through its calls.
            if let Some(c) = &opts.company_data {
                let objs = &lowered.program.objects;
                // The first step (the codeunit's method or `OnRun`).
                let root = crate::baseline::step_routine(lowered, &c.steps()[0]).ok();
                if let Some(root) = root {
                    // A codeunit whose app came from the compile cache has no recorded calls: its whole app is listed.
                    let (refused, what) = if lowered.provided.get(root.0).copied().unwrap_or(false) {
                        (
                            crate::reach::refused_in_app(lowered, objs[root.0].app),
                            "'s app (from the compile cache) holds",
                        )
                    } else {
                        (crate::reach::refused_reached_from(lowered, &[root]), " reaches")
                    };
                    let n: usize = refused.iter().map(|(_, v)| v.len()).sum();
                    eprintln!(
                        "baseline: codeunit {} \"{}\"{what} {n} routines that are refused, for {} reasons{}",
                        c.codeunit,
                        c.name,
                        refused.len(),
                        if opts.quiet_baseline {
                            " (--verbose lists them)"
                        } else {
                            ":"
                        }
                    );
                    if !opts.quiet_baseline {
                        for (reason, routines) in &refused {
                            eprintln!(
                                "baseline:   {:>4}  {}  [{}{}]",
                                routines.len(),
                                crate::refusals::clip(reason, 200),
                                routines.iter().take(3).cloned().collect::<Vec<_>>().join("; "),
                                if routines.len() > 3 { "; ..." } else { "" }
                            );
                        }
                    }
                }
            }
            match Arc::get_mut(&mut engine) {
                Some(e) => e.company_refusal = Some(why.clone()),
                None => panic!("the test engine is shared before the tests start"),
            }
        }
        // Without test data the tests run against the corpus database's company, whose demo rows the runtime does not
        // have (ADR-047 rejected): a Count or IsEmpty of one of those tables before the test wrote to it is refused (`demo_row_tables`).
        // A company the baseline built (`--company-data demotool`) holds the rows its codeunit wrote, not the corpus
        // database's. The refusal is off there because nothing is missing: every row comes from Microsoft's own code
        // (Company-Initialize and the DemoTool, compiled from their source and run to their end, else every test is
        // flagged `ran-after-refused-step`), so a Count or IsEmpty answers from the rows real BC would hold after the same code.
        if opts.test_data.is_none() && opts.company_data.is_none() {
            let demo = crate::baseline::demo_row_tables(lowered);
            if !demo.is_empty() {
                match Arc::get_mut(&mut engine) {
                    Some(e) => e.demo_tables = demo,
                    None => panic!("the test engine is shared before the tests start"),
                }
            }
        }
        share_with_pool(memory.pool(), &engine, baseline_engine.as_ref(), opts);
        let baseline_time = started.elapsed();
        let baseline_rows = baseline_run.as_ref().map(|b| b.baseline.rows());
        let (baseline, baseline_trace, baseline_entered) = crate::baseline::parts(baseline_run);
        // An impact run selects its test codeunits here: after the compile and the install baseline, whose trace says
        // whether the install code reached an impact point (`RunOptions::narrow`).
        if let Some(narrow) = &opts.narrow {
            let input = NarrowInput {
                program: &lowered.program,
                lowered,
                engine: &engine,
                order,
                only: opts.only.as_deref(),
                baseline: baseline_trace.as_deref(),
                baseline_entered: &baseline_entered,
            };
            if let Some(only) = (narrow.0)(&input) {
                opts_only = Some(in_program_order(&only));
            }
        }
        // A debugger is told the program (to place its breakpoints) and starts the tests when its client says so.
        if let Some(ready) = &opts.debug_ready {
            (ready.0)(&DebugReady {
                program: &lowered.program,
                order,
                first_error: lowered
                    .al_diagnostics
                    .first()
                    .map(|d| format!("error {} {}: {}", d.code, d.file, d.message)),
            });
        }
        let tests_started = opts.hooks.phase_starts(true, Phase::Tests);
        let mut outcomes = std::collections::HashMap::new();
        let mut marks_by_test: std::collections::HashMap<(usize, u32, String), Vec<Assumption>> =
            std::collections::HashMap::new();
        let mut times_by_case: std::collections::HashMap<(usize, u32, String), std::time::Duration> =
            Default::default();
        let mut details = std::collections::HashMap::new();
        let mut panics = 0;
        let mut codeunit_times: Vec<CodeunitTime> = Vec::new();
        let mut chain_report = super::ChainReport::default();
        let order_arc: Arc<Vec<usize>> = Arc::new(order.clone());
        let mut list: Vec<TestResult> = Vec::new();
        let mut impact_keys = crate::impact_trace::Interner::default();
        let impact_baseline: Option<Vec<u32>> = baseline_trace.map(|keys| impact_keys.ids(keys));
        let program_apps: Vec<(String, String, String)> = lowered
            .program
            .apps
            .iter()
            .map(|a| (a.id.clone(), a.name.clone(), a.version.clone()))
            .collect();
        let mut suite_work: Vec<(usize, std::time::Duration)> = Vec::new();
        // Every test thread starts from one frozen install baseline (ADR-069), or from a copy of its own read from
        // bytes (`install_snapshot.rs`); either is far cheaper than running the install code again. It is made when a
        // pass first runs on several threads.
        let snapshot_once =
            super::install_snapshot::InstallSnapshots::new(opts.private_baseline, memory.pool().fixed_adder());
        // What the install code left for the codeunits that start from no install baseline: one for the run (`install_once.rs`).
        let installs = Arc::new(super::install_once::RunInstalls::default());
        let passes = Pass::of_run(opts, &opts_only, &memory, order, in_program_order);
        let mut entry_ranges: Vec<std::ops::Range<usize>> = Vec::new();
        // Per finished pass: the reason of its first row that triggered its stop (`Scratch::stop_trigger`).
        let mut triggers: Vec<Option<String>> = Vec::new();
        let mut pass_times: Vec<PassTime> = Vec::new();
        for pass in &passes {
            let start = list.len();
            let pass_started = std::time::Instant::now();
            // The longest time a test thread took to set up its copy of the baseline (`PassTime::reset`), in ns.
            let reset_ns = std::sync::atomic::AtomicU64::new(0);
            // Writing the snapshot the test threads read (the first pass on several threads does it).
            let mut encode_time = std::time::Duration::ZERO;
            let (refused, skip) = pass_refused(install_read_resources, pass, &passes, &triggers);
            // The texts the entry's tests run with; a pass that runs none (`refused`) ran with none.
            let installed = super::install_once::begin_pass(&engine, &pass.resources).filter(|_| refused.is_none());
            let mut triggered: Option<String> = None;
            let (opts_only, limit) = (&pass.only, pass.limit);
            // The test codeunits to run, in the order the report lists them.
            let mut units: Vec<Unit> = Vec::new();
            // Codeunits with RequiredTestIsolation = Disabled under the TestRunnerHub that are not run (suite, id, object, why).
            let mut refused_disabled: Vec<(usize, u32, usize, String)> = Vec::new();
            let mut plans: Vec<super::discovery::Plan> = Vec::new();
            for (si, suite) in suites.iter().enumerate() {
                if opts.execute {
                    // A scratch run: the `OnRun` trigger of one codeunit of the suite's app.
                    if let Some(oi) = on_run_target(lowered, suite.apps.as_deref()) {
                        units.push(scratch_unit(lowered, si, oi, opts, &order_arc, &pass.hooks, clock));
                    }
                    continue;
                }
                let isolation = suite_isolation(lowered, suite, opts, &refused);
                let driver = super::discovery::driver_of(suite, opts);
                let plan = super::discovery::Plan::new(&engine, lowered, si, suite, opts, opts_only);
                for (oi, o) in lowered.program.objects.heads().iter().enumerate() {
                    let is_test = is_selected_test(lowered, oi, suite, opts_only);
                    let Some(id) = o.id.filter(|_| is_test) else { continue };
                    let hub_path = hub_path(suite, opts, driver);
                    let plan_refused = || plan.as_ref().and_then(|p| p.refusal(&engine, lowered, oi, id));
                    let this = unit_runner(lowered, &engine, oi, &isolation, hub_path, opts)
                        .and_then(|t| plan_refused().map_or(Ok(t), Err));
                    match &this {
                        Ok((i, hub, runner)) => units.push(Unit {
                            si,
                            oi,
                            id,
                            isolation: *i,
                            hub: *hub,
                            hub_leg: on_hub(lowered, oi, *hub, hub_path),
                            // Under Disabled isolation OnRun's writes are carried with the rest.
                            carry: (*i != TestIsolation::Disabled && !on_hub(lowered, oi, *hub, hub_path))
                                .then(|| super::chain::carry_why(&engine, lowered, oi, driver))
                                .flatten(),
                            leak: None,
                            without_baseline: false,
                            coverage: opts.coverage,
                            execute: false,
                            capture: opts.capture,
                            order: order_arc.clone(),
                            hooks: pass.hooks.clone(),
                            clock: opts.codeunit_clock(id, clock),
                            impact: opts.impact_trace,
                            run_only: pass.run_only.clone(),
                            on_run_rows: opts.on_run_rows,
                            flags: super::session_flags::SessionFlags::of(opts),
                            report_unpinned_errors: opts.report_unpinned_errors,
                            skip_after_timeout: opts.skip_after_timeout,
                            stop: pass.stop.clone(),
                            perturb: opts.perturb.clone(),
                            run_seed: opts.run_seed,
                            runner: *runner,
                            watch: false,
                            numbers_unmeasured: None,
                            singles_past_stop: false,
                            driver,
                            discovery: None,
                            installs: installs.clone(),
                        }),
                        Err(why) => {
                            if hub_path && requires_disabled(&lowered.program.objects[oi]) {
                                refused_disabled.push((si, id, oi, why.clone()));
                            }
                            for r in test_routines(&lowered.program.objects[oi]) {
                                if refused.is_some() {
                                    if let Some(f) = &pass.hooks.on_test {
                                        f(crate::events::TestEvent::not_run(id, &o.name, &r.name, why));
                                    }
                                }
                                outcomes.insert((si, id, r.name.to_lowercase()), Outcome::NotRun(why.clone()));
                                let not_run = Outcome::NotRun(why.clone());
                                let (app, name) = (order[o.app as usize], o.name.clone());
                                list.push(TestResult::bare(si, app, id, name, r.name.clone(), not_run).skipped(skip));
                            }
                        }
                    }
                }
                plans.extend(plan);
            }
            // `isolation.alone` of a stability run (ADR-058): each test method runs as the only selected test of its
            // codeunit, on a session of its own, as `--run-selected-only` with that one test.
            if opts.perturb.alone && !opts.execute {
                units = units
                    .into_iter()
                    .flat_map(|u| {
                        let names: Vec<String> = test_routines(&lowered.program.objects[u.oi])
                            .map(|r| r.name.to_lowercase())
                            .filter(|n| u.run_only.keeps(u.id, n))
                            .collect();
                        if names.len() < 2 {
                            return vec![u];
                        }
                        names
                            .into_iter()
                            .map(|n| Unit {
                                run_only: RunOnly {
                                    only: Some(Arc::new([(u.id, n)].into_iter().collect())),
                                    ..u.run_only.clone()
                                },
                                ..u.clone()
                            })
                            .collect()
                    })
                    .collect();
            }
            if (opts.check_baseline_rule || std::env::var_os("AL_CHECK_BASELINE_RULE").is_some()) && baseline.is_some()
            {
                check_baseline_rule(lowered, &mut units);
            }
            // Codeunits with RequiredTestIsolation = Disabled under the TestRunnerHub run first, on this thread, in id order:
            // each starts from what the one before it in its suite left, and leaves everything for the later codeunits
            // (QuCommitIsolation.al:695-718 QU_D11_NextCodeunitSees; codeunits run in ascending id order, :18-20).
            use super::chain_walk::Link;
            super::order_hint::numbers_unchained(&mut units, opts.strict_order);
            // Codeunits runner 130450 runs whose OnRun can write (`Unit::carry`) join the chain after them: the hub runs
            // its codeunits first (the file header of corpus:"LT RQ Codeunit A"), and each carries what its OnRun left (leg 1).
            let discovery: Vec<(usize, u8, u32, Link)> = plans.iter().filter_map(|p| p.link(&units)).collect();
            let mut chain: Vec<(usize, u8, u32, Link)> = (0..units.len())
                // A test runner's TestIsolation = Disabled (al-runner --isolation disabled, a runner codeunit of the suite)
                // runs every codeunit this way, in id order: corpus PR 735, IsolProbeReader.Codeunit.al:82-89 and
                // the file header of corpus:"LT SD Isol Commit Reader" (the reader, a higher id, runs after the writer and sees its rows).
                .filter(|&k| units[k].isolation == TestIsolation::Disabled || units[k].carry.is_some())
                .map(|k| {
                    (
                        units[k].si,
                        u8::from(units[k].carry.is_some()),
                        units[k].id,
                        Link::Run(k),
                    )
                })
                .chain(
                    refused_disabled
                        .iter()
                        .map(|(si, id, oi, why)| (*si, 0, *id, Link::Refused(*oi, why.clone()))),
                )
                // ADR-074: BcContainerHelper's discovery pass runs first in its BC session (`discovery.rs`).
                .chain(discovery.iter().cloned())
                .collect();
            // `order.codeunits` of a stability run (ADR-058): under al-runner's `--isolation disabled` the runner picks the
            // order of the test codeunits, so a variant may run them in another order. The TestRunnerHub's ascending id
            // order (RequiredTestIsolation = Disabled, the file header of corpus:"LT QU Codeunit A") is BC's and stays.
            let mut place: std::collections::HashMap<(usize, u32), u32> = std::collections::HashMap::new();
            if opts.isolation == Some(TestIsolation::Disabled)
                && opts.perturb.codeunit_order != crate::stability::MethodOrder::Declared
            {
                let mut suites: Vec<usize> = chain.iter().map(|c| c.0).collect();
                suites.sort_unstable();
                suites.dedup();
                for si in suites {
                    let mut ids: Vec<u32> = chain.iter().filter(|c| c.0 == si).map(|c| c.2).collect();
                    ids.sort_unstable();
                    ids.dedup();
                    for (pos, k) in opts.perturb.codeunit_order.arrange(ids.len()).into_iter().enumerate() {
                        place.insert((si, ids[k]), pos as u32);
                    }
                }
            }
            let place = |si: usize, id: u32| place.get(&(si, id)).copied().unwrap_or(id);
            chain.sort_by_key(|(si, leg, id, _)| (*si, *leg, place(*si, *id)));
            // Whether a codeunit sees what a chain member (suite, id, leg) left: a later id, and for an OnRun carry one that
            // runner 130450 runs too.
            let sees = |si: usize, id: u32, leg: u8, u: &Unit| {
                si == u.si && place(si, id) < place(u.si, u.id) && (leg == 0 || !u.hub_leg)
            };
            chain_report.single_lane.watched = super::single_lane::assign_watches(&mut units, &place, opts);
            super::order_hint::mark_unmeasured_numbers(lowered, &mut units, &place, opts);
            let mut slots: Vec<Option<UnitResult>> = (0..units.len()).map(|_| None).collect();
            chain_report.units += units.len() + chain.iter().filter(|c| matches!(c.3, Link::Refused(..))).count();
            let first_origin = baseline.as_ref().map(al_vm::Baseline::origin);
            // A test thread's own copy of the install baseline: the baseline the first run left, as its snapshot says (over
            // the engine's test data, if it has any); only a baseline that has no snapshot is run again, once per thread.
            let thread_baseline = |snapshot: Option<&super::install_snapshot::InstallSnapshot>| {
                let reset_started = std::time::Instant::now();
                let own = baseline_engine.as_ref().and_then(|e| {
                    snapshot.and_then(|s| s.thread_copy(e, first_origin)).or_else(|| {
                        crate::baseline::run_traced(e, lowered, false, opts.company_data.as_ref(), &opts.perturb, clock)
                            .map(|b| b.baseline)
                    })
                });
                let took = reset_started.elapsed().as_nanos().min(u64::MAX as u128) as u64;
                reset_ns.fetch_max(took, std::sync::atomic::Ordering::Relaxed);
                own
            };
            // ADR-070: under `--strict-order` every BC session is one sequential walk on a thread of its own
            // (`strict_walk.rs`), the single instances moving along, and leaves nothing for `note_leaks`, the parallel part
            // and the lane's analysis to do. By default the walk takes the carry chain only, each member with fresh single
            // instances.
            #[rustfmt::skip]
            let carried = { let walk = super::chain_walk::ChainWalk { engine: &engine, lowered, baseline: baseline.as_ref(), units: &units, trace: opts.trace, limit, pool: memory.pool(), sequential: opts.strict_order, unpinned: None }; if opts.strict_order { super::strict_walk::StrictRun { walk, place: &place, suites: opts.test_suites.as_deref(), refused: &refused_disabled, discovery: &discovery, workers, copies: baseline.is_none() || baseline_engine.is_some(), snapshot: &snapshot_once, thread_baseline: &thread_baseline }.run(&mut slots, &mut details, &mut chain_report); Vec::new() } else { walk.walk(chain, &mut |k, r| slots[k] = Some(r), &mut details, &mut chain_report) } };
            // The other codeunits run as before; one that comes after a Disabled codeunit notes whether it reads a table that
            // codeunit left rows in, and then runs again below, from what it left.
            note_leaks(&mut units, &carried, &sees);
            units
                .iter_mut()
                .for_each(|u| super::discovery::skip_methods_if_raised(u, &chain_report.discovery_raised));
            let rest: Vec<usize> = (0..units.len()).filter(|k| slots[*k].is_none()).collect();
            let results: Vec<UnitResult> = if workers <= 1 || rest.len() < 2 {
                run_serially(
                    &engine,
                    lowered,
                    baseline.as_ref(),
                    rest.iter().map(|&k| &units[k]),
                    &mut details,
                    opts.trace,
                    limit,
                )
            } else {
                // Test codeunits run on a session each and do not share anything (the install baseline is put back for
                // each), so worker threads take them in turn, each with its own copy of the baseline (`threads.rs`).
                let encode_started = std::time::Instant::now();
                let snapshot = snapshot_once.get_or_make(baseline.as_ref().filter(|_| baseline_engine.is_some()));
                encode_time += encode_started.elapsed();
                let own = || thread_baseline(snapshot);
                let run =
                    |b: Option<&al_vm::Baseline>, k: usize| run_unit(&engine, lowered, b, &units[rest[k]], None, limit);
                super::threads::run_parallel(memory.pool(), rest.len(), baseline.as_ref(), &own, &run)
            };
            for (k, mut r) in rest.into_iter().zip(results) {
                let at = carried.iter().rposition(|c| sees(c.0, c.1, c.2, &units[k]));
                let before = at.map(|i| &carried[i]);
                let after = before.map(|(_, _, leg, c)| (After::new(&engine, lowered, c, units[k].oi, *leg), c));
                if let Some((after, c)) = after.filter(|(a, _)| a.read(&r)) {
                    let storage = after.read_storage(&r);
                    // A refusal of every test ends the run; else the codeunit runs again from what the carry left, and the
                    // tests a refusal of some tests names are judged again on that run.
                    if let Some(all @ super::carry_after::Refused::All(_)) = after.outside_refusal(&r) {
                        if let Ok(done) = &mut r.result {
                            all.apply(&mut done.0);
                        }
                    } else {
                        // The run again is the one reported, so `--explain` names its site.
                        let (si, id) = (units[k].si, units[k].id);
                        let mut observe = |name: &str, _: &Outcome, seen: &Observed| {
                            details.insert((si, id, name.to_lowercase()), observed_detail(lowered, seen));
                        };
                        let trace: Option<&mut Observer> = opts.trace.then_some(&mut observe);
                        r = run_unit(&engine, lowered, c.baseline.as_ref(), &units[k], trace, limit);
                        if let (Some(refused), Ok(done)) = (after.refused(&r), &mut r.result) {
                            refused.apply(&mut done.0);
                        }
                        after.mark_read(&mut r);
                        r.note_carry(at, None);
                        chain_report.reruns.push(super::ChainEntry {
                            id,
                            name: lowered.program.objects[units[k].oi].name.clone(),
                            why: if storage {
                                super::RerunWhy::ReachesCarriedStorage
                            } else {
                                super::RerunWhy::ReadCarriedTable
                            },
                            took: r.took,
                            left: false,
                        });
                    }
                }
                slots[k] = Some(r);
            }
            if !opts.strict_order {
                super::single_lane::Lane {
                    lowered,
                    units: &units,
                    place: &place,
                    suites: opts.test_suites.as_deref(),
                }
                .run(&mut slots, &mut chain_report.single_lane);
            }
            super::discovery::refuse_after_pass(&mut slots, &chain_report, &engine, lowered, opts.strict_order);
            let results: Vec<UnitResult> = super::accounted::filled(slots, &units, lowered);
            for r in results {
                suite_work.push((r.si, r.took));
                codeunit_times.push(CodeunitTime {
                    id: r.id,
                    name: lowered.program.objects[r.oi].name.clone(),
                    took: r.took,
                    sidecar_start: r.sidecar_start,
                });
                let o = &lowered.program.objects[r.oi];
                let push = |list: &mut Vec<TestResult>,
                            test: &str,
                            outcome: &Outcome,
                            call_stack: String,
                            assumptions: Vec<Assumption>,
                            time: std::time::Duration,
                            coverage: Vec<(u32, u32)>,
                            messages: Vec<String>,
                            captured: Option<crate::events::CapturedAt>,
                            impact: Vec<u32>| {
                    let (app, name) = (order[o.app as usize], o.name.clone());
                    list.push(TestResult {
                        call_stack,
                        assumptions,
                        time,
                        coverage,
                        messages,
                        captured,
                        impact,
                        ..TestResult::bare(r.si, app, r.id, name, test.to_string(), outcome.clone())
                    })
                };
                match r.result {
                    Ok((done, stacks, times, hits, mut covs, mut scratch)) => {
                        triggered = triggered.or_else(|| scratch.stop_trigger.take()?.kept_in(&done));
                        for (name, outcome) in done {
                            let stack = stacks.iter().find(|(n, _)| *n == name).map(|(_, s)| s.clone());
                            let marks = hits.iter().find(|(n, _)| *n == name).map(|(_, h)| h.clone());
                            let marks = marks.unwrap_or_default();
                            // An empty set is recorded too: it says the test ran through no assumption, which
                            // `recorded_assumptions_in` tells from a test the run recorded nothing for.
                            marks_by_test.insert((r.si, r.id, name.to_lowercase()), marks.clone());
                            let time = times
                                .iter()
                                .find(|(n, _)| *n == name)
                                .map_or(std::time::Duration::ZERO, |(_, d)| *d);
                            let cov = covs
                                .iter()
                                .position(|(n, _)| *n == name)
                                .map(|i| std::mem::take(&mut covs[i].1))
                                .unwrap_or_default();
                            let said = scratch
                                .messages
                                .iter()
                                .position(|(n, _)| *n == name)
                                .map(|i| std::mem::take(&mut scratch.messages[i].1))
                                .unwrap_or_default();
                            let seen = scratch
                                .captured
                                .iter()
                                .position(|(n, _)| *n == name)
                                .map(|i| std::mem::take(&mut scratch.captured[i].1));
                            let touched = scratch
                                .traces
                                .iter()
                                .position(|(n, _)| *n == name)
                                .map(|i| impact_keys.ids(std::mem::take(&mut scratch.traces[i].1)))
                                .unwrap_or_default();
                            push(
                                &mut list,
                                &name,
                                &outcome,
                                stack.unwrap_or_default(),
                                marks,
                                time,
                                cov,
                                said,
                                seen,
                                touched,
                            );
                            scratch.move_order_hint(&name, list.last_mut());
                            if let Some((_, ms)) = scratch.slept.iter().find(|(n, _)| *n == name) {
                                if let Some(last) = list.last_mut() {
                                    last.slept_ms = *ms;
                                }
                            }
                            scratch.move_marks(&name, list.last_mut());
                            if let Some(i) = scratch.entered.iter().position(|(n, _, _)| *n == name) {
                                if let Some(last) = list.last_mut() {
                                    last.entered = std::mem::take(&mut scratch.entered[i].1);
                                    last.dotnet = scratch.entered[i].2;
                                }
                            }
                            times_by_case.insert((r.si, r.id, name.to_lowercase()), time);
                            outcomes.insert((r.si, r.id, name.to_lowercase()), outcome);
                        }
                    }
                    Err(msg) => {
                        panics += 1;
                        let panicked: Vec<&al_ir::Routine> = if opts.execute {
                            lowered.program.objects[r.oi]
                                .routines
                                .iter()
                                .filter(|t| t.is_trigger && t.name.eq_ignore_ascii_case("OnRun"))
                                .collect()
                        } else {
                            test_routines(&lowered.program.objects[r.oi]).collect()
                        };
                        for t in panicked {
                            let outcome = Outcome::NotRun(format!("runtime panic (bug): {msg}"));
                            push(
                                &mut list,
                                &t.name,
                                &outcome,
                                String::new(),
                                Vec::new(),
                                std::time::Duration::ZERO,
                                Vec::new(),
                                Vec::new(),
                                None,
                                Vec::new(),
                            );
                            outcomes.insert((r.si, r.id, t.name.to_lowercase()), outcome);
                        }
                    }
                }
            }
            if !opts.entries.is_empty() {
                entry_ranges.push(start..list.len());
            }
            triggers.push(triggered);
            pass_times.push(PassTime::ended(pass_started, encode_time, &reset_ns, installed));
        }
        let installs_end = super::install_once::end_run(&engine, &installs);
        let login_replay = crate::login_start::phases(&engine);
        let tests_time = tests_started.elapsed();
        memory.pool().unwatch();
        if let (Some((key, _)), Some(cc), Some((origin, read))) = (
            baseline_key.as_ref(),
            opts.compile_cache.as_ref(),
            login_origin.as_ref(),
        ) {
            let now = crate::install::login_records(*origin);
            if !now.is_empty() && now != *read {
                crate::baseline_cache::keep_login(&cc.dir, key, &now);
            }
        }
        // Test codeunits of different runs may overlap in time: a run's time is what its codeunits took.
        let suite_times: Vec<(String, std::time::Duration)> = suites
            .iter()
            .enumerate()
            .map(|(si, suite)| {
                (
                    suite.name.clone(),
                    suite_work.iter().filter(|(i, _)| *i == si).map(|(_, d)| *d).sum(),
                )
            })
            .collect();
        codeunit_times.sort_by_key(|c| std::cmp::Reverse(c.took));
        codeunit_times.truncate(SLOWEST);
        let suites = suites.iter().map(|s| s.name.clone()).collect();
        // The workspace and the lowered program are big: dropping them takes as long as lowering
        // a tenth of the corpus, and nothing waits for it.
        let compile_parts = lowered.timings;
        let coverage_statements = if opts.coverage {
            crate::coverage::statements(&lowered.program, |oi| !lowered.dependency[oi], |a| order[a])
        } else {
            Vec::new()
        };
        let install_met = keep_or_retire_engines(
            (engine, baseline_engine, spare_engine),
            baseline.as_ref().and_then(|b| b.workspace_installs.as_deref()),
            engine_key.map(|key| (key, kept_engines)),
            opts.process_ends_after,
        );
        CorpusRuntime {
            outcomes,
            times: times_by_case,
            default_order: Default::default(),
            suites,
            panics,
            phases: Phases {
                chain: chain_report,
                memory: memory.report(),
                baseline_assumptions: baseline_ids.assumptions,
                baseline_roots,
                compile: compile_time,
                baseline: baseline_time,
                tests: tests_time,
                suites: suite_times,
                compile_parts,
                cache: cache_report.clone(),
                workspace_cache: workspace_cache.clone(),
                engine: engine_time,
                baseline_skipped,
                install_runs: installs_end.runs,
                install_rerun: installs_end.rerun,
                baseline_why: baseline_note,
                compile_cache_skipped,
                source_index,
                slowest: codeunit_times,
                lean: *lean,
                compiles: *compiles,
                baseline_source,
                passes: pass_times,
                install_snapshot: snapshot_once.line(&lowered.program),
                engine_kept,
                login_replay,
                decoded_on_touch: lowered.cached_objects.as_ref().map(|c| c.decoded()),
                work: run_work(*compiles, lowered, ws, cache_report.as_ref(), baseline_rows, &list),
                // Not redone, not warm: the caller sets them.
                ..Default::default()
            },
            details,
            results: list,
            marks: marks_by_test,
            coverage_statements,
            impact_keys: impact_keys.keys,
            impact_baseline,
            program_apps,
            tdd_stubs: lowered.program.tdd_stubs.clone(),
            compile_errors,
            entries: entry_ranges,
            met: install_met,
        }
    }
}

/// What a run sets on an engine on top of what `Engine::with_config` makes: the one list for a new engine, a sibling and a
/// kept engine.
fn set_run_options(e: &mut Engine, opts: &RunOptions) {
    (e.test_data, e.private_test_rows) = (opts.test_data.clone(), opts.private_baseline);
    e.license = opts.license.clone();
    e.emit_version = opts.emit_version.clone();
    e.write_in_try_allowed = opts.allow_write_in_try_functions;
    e.dependencies_published_global = opts.dependencies_published_global;
    e.skipped_apps = opts.skipped_dependencies.clone();
    e.unsourced_objects = opts.unsourced_objects.clone();
    crate::login_start::starts(e).set_limits(opts.login_replay_limits);
}

/// What the run did, counted (`Phases::work`, the work ratchet of `al-test-cli`).
fn run_work(
    compiles: usize,
    lowered: &Lowered,
    ws: &al_sema::Workspace,
    cache_report: Option<&crate::compile_cache::CacheReport>,
    baseline_rows: Option<usize>,
    list: &[TestResult],
) -> RunWork {
    RunWork {
        compiles,
        lower: lowered.work,
        dependency_apps: ws.kinds.iter().filter(|k| **k == al_sema::AppKind::Dependency).count(),
        // The dependency apps a compile cache supplied (objects a kept compile supplied are counted apart,
        // `LowerWork::objects_from_kept`).
        dependency_apps_from_cache: {
            let mut apps: Vec<usize> = (0..lowered.provided.len())
                .filter(|&oi| lowered.provided[oi] && lowered.work.objects_from_kept == 0)
                .map(|oi| ws.objects[oi].app)
                .collect();
            apps.dedup();
            apps.len()
        },
        cache_layers_hit: cache_report.map_or(0, |c| c.layers.iter().filter(|l| l.hit).count()),
        cache_layers_built: cache_report.map_or(0, |c| c.layers.iter().filter(|l| l.built).count()),
        baseline_rows,
        tests_run: list.iter().filter(|r| !matches!(r.outcome, Outcome::NotRun(_))).count(),
    }
}

/// What the install baseline leaves the tests' engine: the tables it could not seed, and the marks its install code
/// followed (the engine works out the other install facts itself).
fn adopt_baseline(
    engine: &mut Arc<Engine>,
    lowered: &al_sema::lower::Lowered,
    opts: &RunOptions,
    b: &crate::baseline::BaselineRun,
) {
    if let Some(marks) = &b.company_triggers_marks {
        crate::company_open_marks::OtherOpens::restore(engine, lowered, opts.perturb.install_order, marks);
    }
    if let Some(e) = Arc::get_mut(engine) {
        e.unseeded = b.engine_unseeded();
    }
}

/// The tests' engine (with several test threads): it shares what `make_engine` worked out from the program with the
/// install baseline's engine (`Engine::sibling`); what `make_engine` sets on top is set again.
fn sibling_of(engine: &Arc<Engine>, opts: &RunOptions) -> Arc<Engine> {
    let mut sibling = engine.sibling();
    if let Some(e) = Arc::get_mut(&mut sibling) {
        set_run_options(e, opts);
    }
    sibling
}

/// What the install code met on the run's engines that the compile left out (`narrowing::take_install`), and what the
/// install routines of the baseline's apps under test met when the baseline came from a file (`installs`); then the engines
/// are kept for a warm server's next request over this compile (`kept`: the key and the slot; the engine the install
/// baseline ran on, and the one the tests ran on when that was another), or freed. The engines hold every compiled routine
/// and the baseline's tables: freeing them on this thread kept the report waiting after the last test. When the process
/// ends right after, they are not freed.
fn keep_or_retire_engines(
    (engine, baseline_engine, spare_engine): (Arc<Engine>, Option<Arc<Engine>>, Option<Arc<Engine>>),
    installs: Option<&[al_vm::SkippedInstall]>,
    kept: Option<(String, &std::sync::Mutex<Option<KeptEngines>>)>,
    process_ends_after: bool,
) -> Met {
    let met = super::narrowing::take_install(
        std::iter::once(&*engine)
            .chain(baseline_engine.as_deref())
            .chain(spare_engine.as_deref()),
    );
    let met = installs
        .into_iter()
        .flatten()
        .fold(met, |m, s| m.or(Met::of_reason(&s.why)));
    let (engine, baseline_engine, spare_engine) = match kept {
        Some((key, kept_engines)) => {
            let (install, tests) = match baseline_engine {
                Some(b) => (b, Some(engine)),
                None => (engine, spare_engine),
            };
            if let Ok(mut k) = kept_engines.lock() {
                if let Some(old) = k.replace(KeptEngines { key, install, tests }) {
                    retire(old);
                }
            }
            (None, None, None)
        }
        None => (Some(engine), baseline_engine, spare_engine),
    };
    retire_at_end((engine, baseline_engine, spare_engine), process_ends_after);
    met
}

impl CorpusRuntime {
    /// With `RunOptions::impact_trace`: the keys that `TestResult::impact` numbers.
    pub fn impact_keys(&self) -> &[String] {
        &self.impact_keys
    }

    /// With `RunOptions::impact_trace`: what the install baseline raised and touched; `None` when none ran.
    pub fn impact_baseline(&self) -> Option<&[u32]> {
        self.impact_baseline.as_deref()
    }

    /// The apps of the compiled program: (id, name, version), in program order.
    pub fn program_apps(&self) -> &[(String, String, String)] {
        &self.program_apps
    }

    /// `--tdd` (ADR-051): the signature of every stub of the compiled program, sorted; empty without `--tdd`.
    pub fn tdd_stubs(&self) -> &[String] {
        &self.tdd_stubs
    }

    /// The errors in the apps under test (`CompileError`); with `RunOptions::stop_on_compile_errors` a run that has
    /// one with an AL code ran no test.
    pub fn compile_errors(&self) -> &[CompileError] {
        &self.compile_errors
    }

    /// Every test the run decided, with its codeunit's name and app, codeunit by codeunit.
    pub fn results(&self) -> &[TestResult] {
        &self.results
    }

    /// With `RunOptions::coverage`: every statement of the workspace's apps (the position ids that
    /// `TestResult::coverage` counts).
    pub fn coverage_statements(&self) -> &[crate::coverage::CoverageStatement] {
        &self.coverage_statements
    }

    /// Where `case` of the run named `suite` was refused or failed; only with `RunOptions::trace`.
    pub fn detail_in(&self, suite: &str, case: &CaseId) -> Option<&TestDetail> {
        let si = self.suites.iter().position(|s| s == suite)?;
        self.details.get(&(si, case.codeunit, case.name.to_lowercase()))
    }

    /// The unprobed assumptions `case` ran through in the run named `suite`: `Some` (empty for a clean test) when the
    /// run decided the case, `None` when it recorded nothing for it (a case it never started, or one it did not pick).
    pub fn recorded_assumptions_in(&self, suite: &str, case: &CaseId) -> Option<&[Assumption]> {
        let si = self.suites.iter().position(|s| s == suite)?;
        self.marks
            .get(&(si, case.codeunit, case.name.to_lowercase()))
            .map(Vec::as_slice)
    }

    /// The unprobed assumptions `case` ran through in the run named `suite`; empty for a clean test and for a case
    /// without a record (see [`recorded_assumptions_in`](Self::recorded_assumptions_in)).
    pub fn assumptions_in(&self, suite: &str, case: &CaseId) -> &[Assumption] {
        self.recorded_assumptions_in(suite, case).unwrap_or(&[])
    }

    /// How long `case` took in the first run.
    pub fn first_time(&self, case: &CaseId) -> std::time::Duration {
        self.times
            .get(&(0, case.codeunit, case.name.to_lowercase()))
            .copied()
            .unwrap_or_default()
    }

    /// How long `case` took in suite `suite` (zero for a test that was not started).
    pub fn time_in(&self, suite: &str, case: &CaseId) -> std::time::Duration {
        self.suites
            .iter()
            .position(|s| s == suite)
            .and_then(|si| self.times.get(&(si, case.codeunit, case.name.to_lowercase())))
            .copied()
            .unwrap_or_default()
    }

    /// How many test methods the run named `suite` reported.
    pub fn cases_in(&self, suite: &str) -> usize {
        self.suites
            .iter()
            .position(|s| s == suite)
            .map_or(0, |si| self.outcomes.keys().filter(|k| k.0 == si).count())
    }

    /// The outcome of `case` in the run named `suite` (the first run has the empty name).
    pub fn outcome_in(&self, suite: &str, case: &CaseId) -> Outcome {
        self.recorded_in(suite, case)
            .unwrap_or_else(|| Outcome::NotRun("test procedure not found in the compiled corpus".into()))
    }

    /// The outcome the run named `suite` recorded for `case`, `None` when it recorded none: the case was not
    /// run and nothing said why (ADR-065 section 2 point 4).
    pub fn recorded_in(&self, suite: &str, case: &CaseId) -> Option<Outcome> {
        self.suites
            .iter()
            .position(|s| s == suite)
            .and_then(|si| super::case_lookup::find(&self.outcomes, si, case.codeunit, &case.name.to_lowercase()))
    }
}

impl CorpusRuntime {
    /// ADR-066 amendment 12 (owner, 2026-11-09): the cases of the test codeunits `listed` (run name, codeunit id) take
    /// their outcome, time and assumptions from `from`, a `--strict-order` run of those codeunits alone. The corpus
    /// harness does this for the order probes of `metrics/strict-order-codeunits.txt`. What this run recorded for them
    /// is dropped first, so a case `from` did not record has no outcome.
    pub fn adopt_cases(&mut self, from: &CorpusRuntime, listed: &BTreeSet<(String, u32)>) {
        let picked =
            |suites: &[String], si: usize, cu: u32| suites.get(si).is_some_and(|s| listed.contains(&(s.clone(), cu)));
        let suites = self.suites.clone();
        self.default_order = self
            .outcomes
            .iter()
            .filter(|((si, cu, _), _)| picked(&suites, *si, *cu))
            .map(|(k, o)| (k.clone(), o.clone()))
            .collect();
        self.outcomes.retain(|(si, cu, _), _| !picked(&suites, *si, *cu));
        self.times.retain(|(si, cu, _), _| !picked(&suites, *si, *cu));
        self.marks.retain(|(si, cu, _), _| !picked(&suites, *si, *cu));
        // The cells of a picked case came from the run whose outcome it no longer shows (review of the cell tap, finding 4).
        self.results
            .iter_mut()
            .filter(|r| picked(&suites, r.suite, r.codeunit))
            .for_each(|r| r.cells = None);
        let to = |si: usize| suites.iter().position(|s| Some(s) == from.suites.get(si));
        for ((si, cu, name), o) in &from.outcomes {
            if let (true, Some(mine)) = (picked(&from.suites, *si, *cu), to(*si)) {
                let key = (mine, *cu, name.clone());
                self.outcomes.insert(key.clone(), o.clone());
                if let Some(t) = from.times.get(&(*si, *cu, name.clone())) {
                    self.times.insert(key.clone(), *t);
                }
                if let Some(m) = from.marks.get(&(*si, *cu, name.clone())) {
                    self.marks.insert(key, m.clone());
                }
            }
        }
    }

    /// The outcome `case` had in this run's default order before [`adopt_cases`](Self::adopt_cases) gave it the
    /// strict run's (ADR-070 decision 5): in the run named `suite`, the first run when `None`. `None` when the case was
    /// not adopted or the default run recorded nothing for it.
    pub fn default_order_recorded(&self, suite: Option<&str>, case: &CaseId) -> Option<Outcome> {
        let si = match suite {
            Some(name) => self.suites.iter().position(|s| s == name)?,
            None => 0,
        };
        super::case_lookup::find(&self.default_order, si, case.codeunit, &case.name.to_lowercase())
    }

    /// The outcome of `case` in the first run (the main corpus app, or the only run).
    pub fn first_outcome(&self, case: &CaseId) -> Outcome {
        self.first_recorded(case)
            .unwrap_or_else(|| Outcome::NotRun("test procedure not found in the compiled corpus".into()))
    }

    /// The outcome the first run recorded for `case`, `None` when it recorded none.
    pub fn first_recorded(&self, case: &CaseId) -> Option<Outcome> {
        super::case_lookup::find(&self.outcomes, 0, case.codeunit, &case.name.to_lowercase())
    }
}

/// What a baseline a warm server keeps over the test data of `engine` depends on (`baseline_cache::read_kept`): the
/// test data and the program the rows read from it are built for.
/// Which apps are dependency apps that depend on a workspace app, directly or through other dependency apps
/// (al-runner issue 6044: a `--dep` app on a workspace app). Such an app cannot come from the compile cache, whose
/// layers are compiled without the workspace apps.
pub(crate) fn dependency_apps_on_workspace(
    apps: &[al_sema::workspace::AppSource],
    kinds: &[al_sema::AppKind],
) -> Vec<bool> {
    let is_dep = |i: usize| kinds.get(i) == Some(&al_sema::AppKind::Dependency);
    let mut marked: Vec<bool> = vec![false; apps.len()];
    let mut ids: Vec<String> = (0..apps.len())
        .filter(|&i| !is_dep(i))
        .map(|i| apps[i].id.to_ascii_lowercase())
        .collect();
    loop {
        let next: Vec<usize> = (0..apps.len())
            .filter(|&i| is_dep(i) && !marked[i])
            .filter(|&i| {
                apps[i]
                    .dependencies
                    .iter()
                    .any(|d| ids.contains(&d.to_ascii_lowercase()))
            })
            .collect();
        if next.is_empty() {
            return marked;
        }
        for i in next {
            marked[i] = true;
            ids.push(apps[i].id.to_ascii_lowercase());
        }
    }
}

fn kept_backing(engine: &Engine) -> String {
    format!(
        "{:?} {:p}",
        engine.test_data.as_ref().map(|td| td.provider.identity()),
        Arc::as_ptr(&engine.program)
    )
}

/// What the kept engines of a warm server were built for besides the program ([`KeptEngines::key`]): the target, whether
/// .NET can run, the test data, the skipped dependency apps and the install order (the install facts an engine keeps are
/// of one order, `install::ensure_facts`). The engines serve only a run with the same.
fn kept_engine_key(
    target: Option<&al_version::Target>,
    dotnet: &al_vm::dotnet::DotNetConfig,
    opts: &RunOptions,
) -> String {
    format!(
        "target={target:?} dotnet={} test_data={:?} license={:?} skipped={:?} write_in_try={} deps_global={} installs={:?}",
        dotnet.host.availability().is_ok(),
        opts.test_data.as_ref().map(|td| td.provider.identity()),
        opts.license.as_ref().map(|l| &l.sha256),
        opts.skipped_dependencies,
        opts.allow_write_in_try_functions,
        opts.dependencies_published_global,
        opts.perturb.install_order,
    )
}

/// Hands the memory pool what the run's threads share ([`shared_bytes_meter`]) and, when the run keeps login starts, the
/// room their caps still leave them (`Pool::reserve`): threads are admitted as if the starts held the most they can
/// (`LoginReplayLimits::most_bytes`, al-runner issue 9173), so a raised `ALRUNNER_LOGIN_REPLAY_MAX_MB` shows in the
/// budget (ADR-073 amendment 2026-11-26, al-runner issue 8211).
pub(super) fn share_with_pool(
    pool: &super::memory::Pool,
    engine: &Arc<Engine>,
    install: Option<&Arc<Engine>>,
    opts: &RunOptions,
) {
    pool.share(shared_bytes_meter(engine, install));
    if opts.keeps_login_starts() {
        let starts = crate::login_start::starts(engine);
        let most = opts.login_replay_limits.most_bytes();
        pool.reserve(Arc::new(move || most.saturating_sub(starts.bytes())));
    }
}

/// What the threads of a run share, for the memory pool (`Pool::share`, which counts what it reads beyond its first
/// reading): the test data rows built once, and the login starts the engine keeps (`login_start.rs`).
/// ADR-069 decision 10: the test data rows the threads build once count once, in the fixed part of the budget. The first
/// thread reads them through the tests' engine, the others through the engine that ran the install code; a sibling
/// engine shares the tests engine's cache (decision 4), which is then counted once.
/// The starts count as what they grew since the meter was made: a kept engine's starts of earlier requests are in the
/// fixed part already, and when this run evicts them the sum does not fall below that reading, so their eviction never
/// hides the test rows' growth (it can count up to the evicted bytes, at most the run's
/// `LoginReplayLimits::most_bytes`, too much).
pub(super) fn shared_bytes_meter(
    engine: &Arc<Engine>,
    install: Option<&Arc<Engine>>,
) -> Arc<dyn Fn() -> u64 + Send + Sync> {
    let tests = engine.shared_test_rows_meter();
    let others = install
        .filter(|e| !e.shares_test_rows_with(engine))
        .map(|e| e.shared_test_rows_meter());
    let starts = crate::login_start::starts(engine);
    let starts_at = starts.bytes();
    Arc::new(move || tests() + others.as_ref().map_or(0, |m| m()) + starts.bytes().saturating_sub(starts_at))
}

/// The engines a warm server kept for runs with `key` (al-runner issue 5856), set for this run as a new engine is:
/// its .NET host, test data and skipped apps, and nothing of what the last run set (the unseeded and demo tables, the
/// company refusal, the resources it gave or read). An engine something still holds is not taken.
fn take_kept_engines(
    kept: &std::sync::Mutex<Option<KeptEngines>>,
    key: &str,
    dotnet: &al_vm::dotnet::DotNetConfig,
    opts: &RunOptions,
) -> (Option<Arc<Engine>>, Option<Arc<Engine>>) {
    let Some(k) = kept.lock().ok().and_then(|mut k| k.take()) else {
        return (None, None);
    };
    if k.key != key {
        retire(k);
        return (None, None);
    }
    let reset = |mut engine: Arc<Engine>| -> Option<Arc<Engine>> {
        let e = Arc::get_mut(&mut engine)?;
        // Every field a run sets, back to what `Engine::with_config` makes; then what `make_engine` sets.
        e.reset_run_state();
        e.dotnet = dotnet.clone();
        set_run_options(e, opts);
        Some(engine)
    };
    let install = reset(k.install);
    let tests = install.as_ref().and(k.tests).and_then(reset);
    (install, tests)
}

/// The isolation BC's TestRunnerHub runs test codeunit `oi` under: its `RequiredTestIsolation`, `None` when that is
/// Codeunit or not set (the codeunit then runs as under Microsoft's runner 130450, QuCommitIsolation.al:331-399 and
/// :719-860 QU_C and QU_N). What the corpus pins are codeunits without handlers (the file header of corpus:"LT QU Codeunit A"), with or
/// without an `OnRun` trigger (with: corpus:"LT RQ Codeunit A", corpus:"LT RQ Function A", corpus:"LT RQ Disabled A";
/// without: corpus:"LT RQ Codeunit B", corpus:"LT RQ Function B", corpus:"LT RQ Disabled B"); the rest is refused, with the reason.
fn hub_isolation(lowered: &Lowered, oi: usize, by_ci_script: bool) -> Result<Option<TestIsolation>, String> {
    let o = &lowered.program.objects[oi];
    let Some(value) = o
        .properties
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case("RequiredTestIsolation"))
        .map(|(_, v)| v.trim().trim_matches(['"', '\'']).to_string())
    else {
        return Ok(None);
    };
    let isolation = match TestIsolation::parse(&value) {
        Some(TestIsolation::Codeunit) => return Ok(None),
        Some(i) => i,
        None => {
            return Err(format!(
                "RequiredTestIsolation = {value}: how BC's TestRunnerHub runs a test codeunit with it is not pinned"
            ));
        }
    };
    // A codeunit the hub does not run is under runner 130450 whatever its RequiredTestIsolation says: Codeunit isolation,
    // and StartSession fails as there (RqIsolationModes.al:9-15, :673-839 RQ_WF and RQ_WD, every version). A codeunit
    // with handlers is one; on the CI script's route so is one without TestPermissions = Disabled.
    let reaches = if by_ci_script {
        ci_script_takes_hub(lowered, oi)
    } else {
        !super::carry_after::has_handlers(lowered, oi)
    };
    if !reaches {
        return Ok(None);
    }
    // An OnRun trigger runs once, before the first test, with no write open; under Function its writes are part of the
    // state each test returns to, under Disabled they persist like the tests' (RqIsolationModes.al:396-472, :532-616).
    Ok(Some(isolation))
}

/// Runs `units` one after the other on this thread, each test under `limit`; with `trace` (`--explain`) it notes what
/// each test observed.
fn run_serially<'a>(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    baseline: Option<&al_vm::Baseline>,
    units: impl Iterator<Item = &'a Unit>,
    details: &mut std::collections::HashMap<(usize, u32, String), explain::TestDetail>,
    trace: bool,
    limit: Option<std::time::Duration>,
) -> Vec<UnitResult> {
    units
        .map(|u| {
            let mut observe = |name: &str, _: &Outcome, seen: &Observed| {
                details.insert((u.si, u.id, name.to_lowercase()), observed_detail(lowered, seen));
            };
            let trace: Option<&mut Observer> = trace.then_some(&mut observe);
            run_unit(engine, lowered, baseline, u, trace, limit)
        })
        .collect()
}

/// Whether the compile may weigh the install baseline and leave it out: it runs only when a selected test can observe
/// it (`observe.rs`). AL_FORCE_BASELINE=1 runs it always: the other side of the differential check, which must show no
/// outcome that changes. A run with a custom test runner keeps it too.
fn may_skip_baseline(suites: &[SuiteRun], opts: &RunOptions) -> bool {
    std::env::var_os("AL_FORCE_BASELINE").is_none()
        && !opts.execute
        // A company built by a codeunit in the baseline is the company every test runs in.
        && opts.company_data.is_none()
        && suites.iter().all(|s| s.runner.is_none())
}

/// Whether test codeunits of `suite` without handlers run on the TestRunnerHub: the corpus CI on BC 28 and later runs
/// them there, under their RequiredTestIsolation (`RunOptions::required_isolation`); BcContainerHelper has no hub
/// (ADR-074).
fn hub_path(suite: &SuiteRun, opts: &RunOptions, driver: super::TestDriver) -> bool {
    suite.runner.is_none() && opts.required_isolation && opts.isolation.is_none() && driver.has_hub()
}

/// Why no test of `pass` runs, given the earlier passes and their rows (as `pass_stopped`), and whether that is the stop
/// of an option rather than a refusal (`TestResult::skipped_by_option`, al-runner issue 8492): the install code read
/// resource files and this entry has resource files of its own, so its install baseline would be another one, which is
/// not made per entry; or `pass_stopped`. Every test of the pass gets the reason (`suite_isolation`).
fn pass_refused(
    install_read_resources: bool,
    pass: &Pass,
    passes: &[Pass],
    triggers: &[Option<String>],
) -> (Option<String>, bool) {
    if install_read_resources && !pass.resources.is_empty() {
        return (Some("the install code read a resource file, and an entry with resource files of its own would need an install baseline of its own (al-runner issue 5635)".to_string()), false);
    }
    let stopped = pass_stopped(pass, passes, triggers);
    let skipped = stopped.is_some();
    (stopped, skipped)
}

/// The reason the stop of `pass` (`stop.rs`) runs no test of it: the first earlier pass with the same stop scope
/// (`Pass::stop`; issue 8210) whose rows triggered the stop. `triggers[k]` is what the codeunit loop recorded for
/// `passes[k]` (`Scratch::stop_trigger`, its first triggering row), one per finished pass, so the `zip` ends at the
/// current pass; the texts of the rows are not matched again (issue 9213). The entries without a group share one scope
/// (the serve protocol refuses a mix of entries with and without one).
fn pass_stopped(pass: &Pass, passes: &[Pass], triggers: &[Option<String>]) -> Option<String> {
    let stop = pass.stop.as_ref()?;
    triggers
        .iter()
        .zip(passes)
        .filter(|(_, p)| p.stop.as_ref().is_some_and(|s| s.scope == stop.scope))
        .find_map(|(t, _)| t.clone())
}

/// The isolation of the runner the test codeunits of `suite` run under, or why none of them runs (`refused`). With
/// `--test-runner ID` (ADR-066) the isolation is that runner's, as for a suite's runner.
fn suite_isolation(
    lowered: &Lowered,
    suite: &SuiteRun,
    opts: &RunOptions,
    refused: &Option<String>,
) -> Result<TestIsolation, String> {
    if let Some(why) = refused {
        return Err(why.clone());
    }
    match suite.runner.or(opts.test_runner.codeunit()) {
        None => Ok(TestIsolation::default()),
        Some(r) => runner_isolation(lowered, r),
    }
}

/// The isolation, hub flag and runner codeunit test codeunit `oi` runs under, from the runner's `isolation`.
fn unit_runner(
    lowered: &Lowered,
    engine: &Arc<al_vm::Engine>,
    oi: usize,
    isolation: &Result<TestIsolation, String>,
    hub_path: bool,
    opts: &RunOptions,
) -> Result<(TestIsolation, bool, Option<usize>), String> {
    let this = match isolation {
        Ok(i) if hub_path => {
            hub_isolation(lowered, oi, opts.hub_by_ci_script).map(|h| h.map_or((*i, false), |h| (h, true)))
        }
        Ok(i) => Ok((opts.isolation.unwrap_or(*i), false)),
        Err(why) => Err(why.clone()),
    };
    // The runner codeunit the unit runs through (ADR-066), or al-runner's own.
    super::al_runner::with_runner(this, opts.test_runner, engine, hub_path)
}

/// Whether test codeunit `oi` runs on the TestRunnerHub: `hub` (under its RequiredTestIsolation Function or Disabled,
/// [`hub_isolation`]), or on the hub path (`RunOptions::required_isolation`, no runner codeunit) under Codeunit isolation.
/// Whether the hub runs its codeunits before runner 130450 runs the others is not pinned (the file header of
/// corpus:"LT RQ Codeunit A" states it in the header only; corpus issue #1559; `strict_walk.rs` `Unpinned`).
fn on_hub(lowered: &Lowered, oi: usize, hub: bool, hub_path: bool) -> bool {
    hub || (hub_path && ci_script_takes_hub(lowered, oi))
}

/// Which leg of the corpus CI script runs test codeunit `oi`: the TestRunnerHub one without handlers, with
/// TestPermissions = Disabled, without a `TestPermissions` attribute on a test method and without a test method that
/// names a test runner codeunit (al-sema `lower/ci_script_leg.rs`), runner 130450 every other one (ADR-074; the file
/// header of corpus:"LT RQ Codeunit A", lines 10-16). The script's other rules (modal calls, `Unhandled UI`,
/// NumberSequence with asserterror, API test pages) are not followed here. The script reads the attribute's argument as
/// written, so every qualified value counts, `TestPermissions::Disabled` too (measured: corpus PR 3251).
/// `on_hub` asks it for a codeunit that sets no hub isolation, on both routes; `hub_isolation` asks it for one that
/// does, on the CI script's route (`RunOptions::hub_by_ci_script`); `held_login::mark_carried` for the measured holder
/// of the run's one login.
pub(super) fn ci_script_takes_hub(lowered: &Lowered, oi: usize) -> bool {
    let object = &lowered.program.objects[oi];
    let property = |name: &str, value: &str| {
        object
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case(name) && v.trim().eq_ignore_ascii_case(value))
    };
    let own_permissions = |r: &al_ir::Routine| {
        let named = |name: &str| r.attributes.iter().any(|a| a.name.eq_ignore_ascii_case(name));
        named("Test") && named("TestPermissions")
    };
    !super::carry_after::has_handlers(lowered, oi)
        && property("TestPermissions", "Disabled")
        && !property(al_ir::CI_SCRIPT_NAMES_TEST_RUNNER, "Yes")
        && !object.routines.iter().any(own_permissions)
}

/// AL_CHECK_BASELINE_RULE=1 (`RunOptions::check_baseline_rule`): the verification of `observe.rs`. The baseline runs as
/// usual, but each test codeunit the rule calls free of it starts on an empty store. A run compared with a normal one must
/// show no outcome that differs (`tools/baseline_rule_check.sh`).
fn check_baseline_rule(lowered: &Lowered, units: &mut [Unit]) {
    let list = std::env::var("AL_CHECK_BASELINE_RULE").is_ok_and(|v| v == "list");
    for u in units.iter_mut() {
        let why = crate::observe::may_observe_baseline(lowered, &[u.oi]);
        if let (true, Some(why)) = (list, &why) {
            eprintln!(
                "baseline rule check: {} may observe it: {why}",
                lowered.program.objects[u.oi].name
            );
        }
        // A codeunit that hands its own data to the later codeunits (Disabled isolation, or an OnRun under runner 130450
        // whose writes carry) keeps the baseline: on an empty store it would hand them that store, which no normal run
        // does.
        let o = &lowered.program.objects[u.oi];
        let hands_on = u.isolation == TestIsolation::Disabled
            || (u.carry.is_some()
                && o.routines
                    .iter()
                    .any(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun")));
        u.without_baseline = why.is_none() && !hands_on;
    }
    eprintln!(
        "baseline rule check: {} of {} test codeunits run without the baseline",
        units.iter().filter(|u| u.without_baseline).count(),
        units.len()
    );
}

/// Every outcome of a codeunit becomes not run, for `why`.
pub(super) fn refuse_all(done: &mut [(String, Outcome)], why: &str) {
    refuse_from(done, 0, why);
}

/// The outcomes of a codeunit from index `first` on become not run, for `why`.
pub(super) fn refuse_from(done: &mut [(String, Outcome)], first: usize, why: &str) {
    for (_, o) in done.iter_mut().skip(first) {
        // A test the run did not reach before it stopped at its memory limit keeps that reason (ADR-066 amendment 10).
        if !super::memory::stopped_by_limit(o) {
            *o = Outcome::NotRun(why.to_string());
        }
    }
}

/// The test codeunit's `RequiredTestIsolation` is Disabled.
fn requires_disabled(o: &al_ir::Object) -> bool {
    o.properties.iter().any(|(k, v)| {
        k.eq_ignore_ascii_case("RequiredTestIsolation") && TestIsolation::parse(v) == Some(TestIsolation::Disabled)
    })
}

/// What the AL compiler knows of each app under test from its app.json (`target`, `runtime`, keys), for the checks that
/// depend on it (`al_sema::alcodes::check_context`: AL0296 for an OnPrem method a Cloud app calls). The app compiles for
/// the run's BC major. A dependency app, or an app whose manifest was not read (no `target`), has none: alc vetted the
/// first, and the second's target is not known.
fn app_contexts(
    apps: &[al_sema::workspace::AppSource],
    kinds: &[al_sema::AppKind],
    manifests: &[Manifest],
    target: Option<&al_version::Target>,
) -> Vec<(String, al_sema::alcodes::AppContext)> {
    use al_sema::alcodes::{AppContext, AppTarget};
    apps.iter()
        .zip(kinds)
        .zip(manifests)
        .filter(|((_, k), _)| **k != al_sema::AppKind::Dependency)
        .filter_map(|((a, _), m)| {
            let app_target = match m.target.to_ascii_lowercase().as_str() {
                "cloud" => AppTarget::Cloud,
                "onprem" => AppTarget::OnPrem,
                "extension" => AppTarget::Extension,
                "internal" => AppTarget::Internal,
                _ => return None,
            };
            Some((
                a.id.clone(),
                AppContext {
                    target: app_target,
                    runtime: m.runtime,
                    app_json_keys: m.app_json_keys.clone(),
                    bc_major: target.map(|t| u32::from(t.bc.major)),
                },
            ))
        })
        .collect()
}

/// What `--explain` keeps of a test that just ended: its error, and where it was raised or refused.
pub(super) fn observed_detail(lowered: &Lowered, seen: &Observed) -> explain::TestDetail {
    let mut d = explain::detail(
        &lowered.program,
        seen.site,
        seen.error.map(|e| explain::ErrorInfo {
            message: e.message.clone(),
            code: e.code.clone(),
            call_stack: e.call_stack.clone(),
        }),
    );
    d.refused_in = seen.refused_in.map(|(o, r)| explain::describe_refused(lowered, o, r));
    d
}

/// ADR-063: the kept compile grown by the run's other apps, which follow its apps in `apps`. The kept apps' sources are
/// not read again: the kept compile has them. With `keep` (a pass another pass follows), what the grown compile keeps
/// for it: the next pass has the kept compile's apps, not this pass's own.
#[allow(clippy::too_many_arguments)]
fn grow_from_kept(
    mut kept: KeptCompile,
    keep: bool,
    manifests: &[Manifest],
    mut apps: Vec<al_sema::workspace::AppSource>,
    kinds: &[al_sema::AppKind],
    dep_symbols: &[Option<BTreeSet<String>>],
    symbols: &BTreeSet<String>,
    catalog: &al_builtins::catalog::Catalog,
    roots: al_sema::check::Roots,
) -> Result<(al_sema::Workspace, al_sema::lower::Lowered, Option<GrowKept>), String> {
    let n_kept = kept.ws.apps.len();
    // The grown compile's implied dependencies are this pass's (al-sema `workspace/implied_use.rs`).
    kept.ws
        .set_implied_dependencies(internals_grant::implied_dependencies(&apps, manifests));
    let more = apps.split_off(n_kept);
    retire(apps);
    let grow = if keep { al_sema::lower::grow_growable } else { grow_only };
    let (ws, lowered, growable) = grow(
        kept.ws,
        kept.growable,
        kept.program,
        more,
        kinds[n_kept..].to_vec(),
        symbols,
        &dep_symbols[n_kept..],
        catalog,
        roots,
    )
    .map_err(|(_, why)| format!("growing the kept compile: {why}"))?;
    let kept = growable.map(|growable| GrowKept {
        growable,
        app_symbols: dep_symbols.to_vec(),
        shared: n_kept,
    });
    Ok((ws, lowered, kept))
}

/// [`al_sema::lower::grow`] in the shape of [`al_sema::lower::grow_growable`], keeping nothing.
#[allow(clippy::too_many_arguments)]
fn grow_only(
    ws: al_sema::Workspace,
    kept: al_sema::lower::Growable,
    program: Arc<al_ir::Program>,
    apps: Vec<al_sema::workspace::AppSource>,
    kinds: Vec<al_sema::AppKind>,
    symbols: &BTreeSet<String>,
    app_symbols: &[Option<BTreeSet<String>>],
    catalog: &al_builtins::catalog::Catalog,
    roots: al_sema::check::Roots,
) -> al_sema::lower::Grown {
    al_sema::lower::grow(ws, kept, program, apps, kinds, symbols, app_symbols, catalog, roots)
        .map(|(ws, l)| (ws, l, None))
}

/// Each unit that comes after a carry-chain member (`sees`) notes the tables the last such member left rows in
/// (`Unit::leak`): reading one makes it run again from what that member left.
fn note_leaks(units: &mut [Unit], carried: &[super::chain_walk::Carry], sees: &dyn Fn(usize, u32, u8, &Unit) -> bool) {
    for u in units.iter_mut() {
        if let Some((_, _, _, c)) = carried.iter().rev().find(|(si, id, leg, _)| sees(*si, *id, *leg, u)) {
            if u.leak.is_none() {
                u.leak = super::carry_after::leak(Some(c));
            }
        }
    }
}

/// Test codeunits as (caller app, id), in the program's app numbering (`order`: program app -> caller app).
fn in_program_order(order: &[usize], v: &[(usize, u32)]) -> Vec<(usize, u32)> {
    let mut new_of = vec![0; order.len()];
    for (new, &old) in order.iter().enumerate() {
        new_of[old] = new;
    }
    v.iter().map(|&(a, id)| (new_of[a], id)).collect()
}

/// The first compile error as a debugger's client is told it (`DebugReady::first_error`); a parse error has no code.
fn first_error_line(e: &super::CompileError) -> String {
    let code = if e.code.is_empty() {
        String::new()
    } else {
        format!("{} ", e.code)
    };
    format!("error {code}{}:{}:{}: {}", e.file, e.line, e.column, e.message)
}
