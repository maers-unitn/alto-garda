# MAERS — Adaptive, multi-level regional seismic risk assessment

> **Status:** this repository accompanies a manuscript currently **under review** at the
> *International Journal of Disaster Risk Reduction*. Code and results may change during
> the revision process. The citation below will be updated upon publication.

<p align="center">
  <img src="docs/figures/pbee-framework.png" alt="Adaptive PBEE workflow: hazard with microzonation, multi-level exposure and fragility logic tree, scenario risk assessment in OpenQuake" width="850">
</p>

## Overview

MAERS is an uncertainty-aware framework for regional seismic risk assessment that
operationally implements Performance-Based Earthquake Engineering (PBEE) on top of the
[OpenQuake engine](https://github.com/gem/oq-engine). It accounts for spatially variable
site effects, heterogeneous building stock and incomplete data availability through:

- **Hazard module** — scenario ground-motion fields with three levels of site
  characterization: stiff-soil reference (**nMZ**), partial microzonation through
  site-specific V<sub>S,30</sub> (**pMZ**), and complete microzonation through empirical,
  station-specific amplification functions (**cMZ**).
- **Exposure module** — multi-level building taxonomy with different Levels of Detail
  (**LoD#0** coarse inventory, **LoD#1** targeted field/UAV survey), with Monte Carlo
  sampling of missing or ambiguous attributes.
- **Uncertainty quantification** — two-level logic tree (fragility models × taxonomy
  realizations), combined with Monte Carlo simulation of spatially cross-correlated
  ground-motion fields.
- **Resonance screening** — first-order soil–structure resonance susceptibility map from
  the same microzonation and exposure data.

The framework is tested against the 1976 Santa Lucia earthquake (M<sub>L</sub> 4.3) in the
Alto Garda valley (Trentino, Northern Italy), using post-event damage and loss data as a
benchmark.

## Repository structure

adaptive-pbee-alto-garda/
├── README.md · CITATION.cff · environment.yml · .gitignore
├── config/              paths.py (tutti i percorsi, relativi) · README
├── data/
│   ├── exposure/
│   │   ├── real/        solo README (dati reali)
│   │   ├── example/     LOD0_Randomized_Example · LOD1_Randomized_Example · expected_counts.csv · README
│   │   └── common/      Comuni · Comuni_reshaped · R_Stations_Voronoi · Stazioni_R0xx_complete · Voronoi_cluster_attributes
│   ├── hazard/          Microzonation (cMZ) · Vs30 (pMZ) · STIFF_Soil (nMZ) · input/ (MASW, MASW_Voronoi_correct, Stazioni_TNxx_complete, TN_Stations_Voronoi_correct)
│   ├── vulnerability/   fragility_branch_1..8.csv · fragility_sources.csv · README
│   └── observed_1976/   riva_damage_losses.csv (Tabella 4) · README
├── pipeline/            notebook in ordine di lancio (sotto) · README
├── analysis/matlab/     m11 · m12 · m13 · extras/uncertainty_decomposition.m
├── tools/               randomize_building_positions_LOD0 / _LOD1
├── results/{example,paper}/
|   ├── example/         cartelle di lavoro e risultati attesi
|   ├── paper/           solo README (questi risultati si possono ottenere solo con i dati reali)
└── docs/                exposure_harmonization_algorithm.tex/pdf (Algorithm 1a/1b) · README


## Requirements

- OpenQuake engine **3.20.1** (version used for all results in the paper)
- Python ≥ 3.X <!-- TODO -->
- Additional dependencies: see `requirements.txt` / `environment.yml` <!-- TODO -->

```bash
# TODO: installation instructions
```

## Reproducing the results of the paper

| Paper item | Description | Script / configuration |
|---|---|---|
| Fig. 6 | Attributes donuts chart | 05b_exploratory_plot_fig6.ipynb |
| Table 5, 6 | Damage and losses results | m11_uncertainty_propagation.m |
| Table 7 | Goodness of fit (z-scores) | m12_goodness_of_fit.m |
| Fig. 11 | Loss exceedance curves per fragility branch | m13_loss_curves.m |

Random seeds, number of ground-motion realizations (500 per GMPE) and number of taxonomy
realizations are set in `TODO`.

## Data availability

The framework relies on third-party datasets, which are **not all redistributable**.

| Dataset | Source | Included in this repo |
|---|---|---|
| Microzonation (amplification functions, V<sub>S,30</sub>, H/V f<sub>0</sub>) | OGS & Servizio Geologico PAT (Laurenzano et al., 2022) | TODO (yes / no / on request) |
| Building footprints, LiDAR heights | Provincia Autonoma di Trento | TODO |
| Building census statistics | ISTAT | TODO |
| OpenStreetMap-derived attributes | © OpenStreetMap contributors (ODbL) | TODO |
| Building heights (DNN) | GlobalBuildingAtlas (Zhu et al., 2025) | TODO |
| 1976 damage and loss observations | Post-event reconnaissance reports | TODO |

## Disclaimer / Avvertenza

EN. All results in this repository and in the associated maps, including damage states and losses estimated for individual buildings, are produced solely for scientific research. They derive from probabilistic models based on incomplete data and simplifying assumptions, are affected by significant uncertainty (quantified in the reference publication), and refer to a reconstructed scenario of the 1976 Santa Lucia earthquake. They do not constitute an assessment of the safety, vulnerability or fitness for use of any building, a forecast of future earthquakes, an alert, or any form of risk communication or civil-protection guidance. In particular, a low or null estimated damage for a building must not be interpreted as an indication of its safety. Building-specific assessments must be performed by licensed professionals under the applicable regulations; information on seismic risk and protective actions is provided exclusively by the competent civil-protection authorities. The authors and their institutions accept no liability for any use of these results other than research.

IT. Tutti i risultati riportati in questo repository e nelle mappe associate, compresi i livelli di danno e le perdite stimati per i singoli edifici, sono prodotti esclusivamente a fini di ricerca scientifica. Derivano da modelli probabilistici basati su dati incompleti e su ipotesi semplificative, sono affetti da incertezze significative (quantificate nella pubblicazione di riferimento) e si riferiscono alla ricostruzione di uno scenario del terremoto di Santa Lucia del 1976. Non costituiscono una valutazione della sicurezza, della vulnerabilità o dell'agibilità di alcun edificio, né una previsione di terremoti futuri, né un'allerta o una qualsiasi forma di comunicazione del rischio o di indicazione di protezione civile. In particolare, un danno stimato basso o nullo per un edificio non deve essere interpretato come indicazione della sua sicurezza. Le valutazioni sul singolo edificio devono essere eseguite da professionisti abilitati secondo la normativa vigente; le informazioni sul rischio sismico e sulle misure di autoprotezione sono fornite esclusivamente dalle autorità di protezione civile competenti. Gli autori e le istituzioni di afferenza declinano ogni responsabilità per usi dei risultati diversi da quelli di ricerca.

## How to cite

If you use this code, please cite the article and software.
GitHub's **"Cite this repository"** button (top right) generates the citation from
[`CITATION.cff`](CITATION.cff).

> Ugolini, F., Nardin, C., Broccardo, M. *Advancing regional seismic risk assessment
> through adaptive, multi-level data integration and uncertainty quantification:
> Application to Alto Garda, Italy.* Manuscript under review, International Journal of
> Disaster Risk Reduction.

## License

Code: Apache License 2.0 (see [`LICENSE`](LICENSE)). <!-- TODO: confirm with all authors -->
Data produced by the authors: CC BY 4.0, unless stated otherwise. Third-party data remain
subject to their original licenses.

## Acknowledgements and funding

This research is supported by the Dipartimento Protezione Civile della Provincia Autonoma
di Trento through the project *"Next Generation of Exposure and Seismic Risk Maps for the
Trentino Region"*, and by the Marie Skłodowska-Curie programme through the REACTIS project
(Grant Agreement No. 101147351). Views and opinions expressed are those of the authors only
and do not necessarily reflect those of the Provincia Autonoma di Trento, the European
Union or REA. Neither the Provincia Autonoma di Trento, the European Union nor the granting
authority can be held responsible for them.

## Contacts

- Federico Ugolini — federico.ugolini@unitn.it
- Chiara Nardin — cnardin@ethz.ch
- Marco Broccardo - marco.broccardo@unitn.t

Department of Civil, Environmental and Mechanical Engineering, University of Trento
