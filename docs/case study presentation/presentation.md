---
title: Comparing Power Take-Off Architectures of Wave-Driven Desalination Using Custom Simscape Domain
subtitle: "**Nate DeGoede**  
<br>  
<small>  
SEA Lab Meeting<br> 
December 15th, 2026  
</small>"
  
format:
  revealjs:
    auto-stretch: true  # Ensures content resizes properly
    plugins: [chalkboard]
    chalkboard: true
transition: fade 
footer: '<img src="figs/sealab-mathworks-logo.png" style="height: 70px;">'
colorlinks: true
auto-stretch: true
css: mathworks.css
csl: asme.csl
slider: true
slideNumber: true
incremental: false
bibliography: ../../pubs/src/references.bib
title-slide-attributes:
  data-background-image: "figs/mathworks.svg"
  data-background-size: "400px"
  data-background-opacity: "0.3"
  data-background-position: "center 70%"
---

:::: {.latex mathjax="true"}
\definecolor{orange}{RGB}{230,159,0}
\definecolor{skyblue}{RGB}{86,180,233}
\definecolor{bluishgreen}{RGB}{0,158,115}
\definecolor{yellow}{RGB}{240,228,66}
\definecolor{blue}{RGB}{0,114,178}
\definecolor{vermilion}{RGB}{213,94,0}
\definecolor{reddishpurple}{RGB}{204,121,167}
::::

## Presentation Overview

- Desalination paper content review
- Where do I need more background in the paper?
- What results can I cut?
- Claude put content of paper into presentation form, I was curious how that would go

# Introduction

## The Freshwater Crisis

- In 2022, ~2.2 billion people lacked safely managed drinking water, and 3.5 billion lacked safely managed sanitation [@UNwater2025]
- Freshwater demand expected to rise 55% by 2050 [@OECD2024]
- Freshwater resources becoming more scarce due to climate change [@nytdrought], urbanization, and pollution
  - More frequent and severe droughts
  - Melting glaciers and snowpacks [@UNwater2025]
  - Rising sea levels → saltwater intrusion into coastal aquifers [@IGRAC2024]

## Seawater Reverse Osmosis (SWRO)

- ~65% of global seawater desalination capacity in 2018 [@Li2018]
- Energy intensive: 2–4 kWh/m$^3$ [@Li2018]
- Energy accounts for ~25%–40% of the overall cost of water [@blue_econ]
- If fossil-fuel powered, contributes to climate change, exacerbating water scarcity [@nytdrought]
- To be sustainable, SWRO must be powered by renewable energy

## Renewable-Powered SWRO
:::{.small-text}
- **Solar:** natural fit for arid locations, widely used and flexible [@Elkadeem2024]
- **Wind:** offshore wind co-located with coastal SWRO plants [@GarciaRodriguez2001; @Forstmeier2007; @Goekcek2016]
- **Wave:**
  - Co-located with coastal SWRO, complementary operational characteristics [@blue_econ]
  - WECs can directly supply high-pressure seawater via hydraulic power take-off (PTO) [@Davies2005]
  - Direct drive avoids intermediate energy conversion steps → potentially more efficient
:::

## The Modeling Gap
:::{.small-text}
- WEC power oscillates over individual wave cycles and varies as sea conditions change
  - → variable feed pressure to the SWRO system
- Variability can be reduced through PTO design [@Hopkins2014; @Simmons2023] and control [@Bacelli2009], but never eliminated
- Variable feed conditions impact freshwater production, quality, and recovery ratio [@Kurby2025]
- Existing tools, WaterTAP [@water-tap] and WAVE [@wave], only model steady-state processes
  - Not easily integrated into broader system simulation environments
- WEC and SWRO are tightly coupled → system-level analysis requires co-simulation [@RE2026]
:::

## SWRO Models in Wave-Driven Desalination Studies

- Many use a linear membrane resistance coefficient fitted to a nominal feed condition [@Yu2018; @Brodersen2022; @Suchithra2022; @Simmons2023; @RE2026]
- Many use a fixed osmotic pressure drop over the membrane based on assumed feed and permeate conditions [@Yu2018; @Simmons2023; @RE2026]
- **Need:** SWRO modeling tools that capture dynamic desalination processes and integrate easily with WEC modeling tools

## This Work

- An open-source toolbox for modeling dynamic desalination systems
  - Simscape library with a custom fluid domain
  - Easy integration with WEC-Sim [@wecsim]
- Toolbox overview: governing equations, best practices, and validation
- Case study: comparing PTO architectures for wave-driven desalination using the toolbox

# Simscape Toolbox

## Simscape

- MathWorks' product for rapid modeling and simulation of physical systems within Simulink [@simscape]
- Models are created by linking components through physical connections → intuitive
- Lives in the Simulink environment → integrates with tools engineers already use
- WEC-Sim [@wecsim] is in Simulink → Simscape PTO models integrate easily with WEC-Sim WEC models

## Custom Domain

- Built off the Simscape Fluids thermal liquid domain
- Adds state variable $c_x$ [kg/m$^3$]: concentration of solute $x$
  - Solute mass flow is conserved across nodes
- Enables modeling separation processes, like SWRO, via components with different resistances to solute and solvent
- New solute parameters: diffusivity $D_x$ [m$^2$/s], molar mass $M_x$ [kg/mol], density $\rho_x$ [kg/m$^3$]

## Osmotic Pressure

- Osmotic pressure function can be adjusted to any preferred formulation
  - Default: Van't Hoff [@separationprocesses]
- Seawater formulation used in this case study [@Wu2025]:

$$
\pi = c_{x}\times 0.741829 + (c_{x})^2 \times 0.00111004
$$

- $\pi$ in bar, $c_x$ salt concentration in g/L

## Port Transport
:::{.small-text}
- Solute mass flux through a port blends diffusion and advection continuously
- Well-posed across the full range of flow conditions, including zero flow

$$\dot{M}_x \rho = \frac{\dot{M}_x^* + \dot{M}}{2} \, c_\text{in} - \frac{\dot{M}_x^* - \dot{M}}{2} \, c_\text{out}$$

$$\dot{M}_x^* = \sqrt{\dot{M}^2 + 4G_x^2}, \qquad G_x = \frac{D_x \rho A}{\ell}$$

- $\dot{M}$ [kg/s]: solvent mass flow rate, $A$: port area, $\ell$: diffusion length scale, $G_x$ [kg/s]: diffusive conductance
:::

## Port Transport: Limiting Cases
:::{.small-text}
- Zero mass flow ($\dot{M} \to 0$, so $\dot{M}_x^* \to 2G_x$) recovers Fickian diffusion:

$$
\dot{M}_x = \frac{D_x A}{\ell} \Delta c
$$

- No concentration gradient ($c_\text{in} = c_\text{out} = c$) recovers pure advection:

$$
\dot{M}_x = \dot{M} \frac{c}{\rho} = \dot{M} x
$$

- $\ell$ is an independent parameter, decoupled from port geometry: a physical length scale of the problem, not a property of the port
:::

## Membrane Model
:::{.small-text}
$$
\dot m_w = A_w A_m (\Delta P - \Delta \pi)\rho_w
\qquad\qquad
\dot m_x = B_x A_m \Delta c_x
$$

- $A_w$ [m$^3$/N-s]: water permeability, $B_x$ [m/s]: salt transport parameter, $A_m$ [m$^2$]: membrane area
- $\Delta P$, $\Delta \pi$ [Pa]: pressure and osmotic pressure differences, $\Delta c_x$: concentration difference across membrane
- $A_w$ and $B_x$ can be specified as:
  - Constants: appropriate near the conditions they were characterized at
  - Functions of net driving pressure: captures dependence of permeability on operating conditions [@Kurby2025]
:::

## Discretized Membrane

- SWRO membranes, like the FilmTec™ SW30-4040 [@SW30-4040], are spiral-wound tubes often over 1 m long

- Membrane modeled as $N$ unit membrane elements in series

![](figs/membrane_schematic.svg){fig-align="center" width="85%"}

## Concentration Polarization
:::{.small-text}
- Water pushed through the membrane deposits salt near the membrane surface
- Salt takes time to diffuse back into the bulk → membrane sees a higher concentration than the bulk feed
- **Option 1:** small supplementary volume between bulk pipe element and membrane
  - Near-wall concentration emerges from port diffusion dynamics
  - Hard to assign good values for the port length and volume
- **Option 2:** apply a concentration polarization factor (CPF) to the feed-side concentration [@Baker2012]
:::

## Concentration Polarization Factor

$$
\text{CPF} = \exp\left( \frac{\dot m_w}{A_m\rho_w k} \right),
\qquad
k = \frac{Sh \, D_x}{d_h}
$$

$$
Sh = 0.14 \, Re^{0.64} \, Sc^{0.42},
\qquad
Re = \frac{v_\text{feed} \, d_h}{\nu},
\qquad
Sc = \frac{\nu}{D_x}
$$

- $k$ [m/s]: mass transfer coefficient, $d_h$ [m]: feed channel hydraulic diameter
- $Sh$: Sherwood number from empirical correlation [@Koutsou2009]
- $v_\text{feed}$: mean feed channel velocity, $\nu$: kinematic viscosity of the feed

## Validation

Replicate experiments of Sitterley et al. (2025) [@Kurby2025]

:::{.small-text}

| Experiment or Simulation | Feed Pressure [psi] | Flux [LMH] | Permeate Salt Concentration [mg/L] |
|:---:|:---:|:---:|:---:|
| Experiment | 500 | 4.7 ± 0.5 | 770 |
| Simulation | 500 | 5.1 | 714 |
| Experiment | 700 | 18.9 ± 0.5 | 260 |
| Simulation | 700 | 18.8 | 259 |
| Experiment | 900 | 32.9 ± 0.5 | 180 |
| Simulation | 900 | 34.5 | 164 |

:::

# Case Study Overview

## WEC Architecture

:::: {.columns}
::: {.column width="50%"}
:::{.small-text}
- Many design architecture decisions in wave-driven desalination → accurate modeling helps compare trade-offs
- Compare hydraulic circuit architectures for a common WEC architecture
  - Oscillating surge WEC driving a crank-rocker pumping mechanism
  - Used in [@Folley2009; @Yu2018; @Brodersen2022; @Simmons2023; @RE2026] with different hydraulic circuits
:::
:::
::: {.column width="50%"}
![](figs/wdds.svg){fig-align="center"}
:::
::::

## Basic Hydraulic Circuit [@Mi2023; @RE2026]

![](figs/basiccircuit.svg){fig-align="center" width="50%"}

## Increased Brine Resistance

- Energy analysis of the basic system: much of the harnessed wave energy is dissipated in the brine throttle valve
- Naive fix: increase flow restriction in the brine throttle valve
  - Reduces brine flow, forcing more water out as permeate
- In reality, other complexities prevent this from working well (see Results)

## Batch Reverse Osmosis (BRO) [@Brodersen2022]

![](figs/brocircuit.svg){fig-align="center" width="70%"}

## Energy Recovery Unit (ERU) [@Folley2009; @Yu2018]

![](figs/erucircuit.svg){fig-align="center" width="70%"}

## Sea States
:::{.small-text}
- Relative performance of each design expected to change with wave conditions → simulate each PTO under 20 sea states
- Same sea states as DeGoede and Haji (2025) [@RE2026]
- Hourly $H_s$ and $T_p$ data 2015–2024 from NOAA NDBC [@ndbc] at five buoys:
  - Guam (52200), Hilo HI (51206), Santa Monica Bay (46221), San Juan PR (41053), Georges Bank (44011)
- K-means clustering [@Arthur2007]: 10 sea states per buoy, then cluster the 50 into 20 final sea states
:::

## Sea State Clusters

![](figs/all_buoys_clusterclusters.svg){fig-align="center" width="90%"}

# System Modeling

## Two Coupled Models

- **Hydrodynamics model:** dynamics of the WEC and its interactions with the ocean surface
- **PTO model:** relates WEC motion to the resulting PTO force on the WEC and simulates PTO performance

## WEC Equation of Motion
:::{.smaller-text}
$$
I\ddot{\xi} = f_e - f_r - f_b - f_v - f_f - f_u
$$

- From Falnes and Kurniawan (2020) [@falnes2020]
- $I$: inertia, $\xi$: body motion
- $f_e$: excitation, $f_r$: radiation, $f_b$: hydrostatic, $f_v$: viscous drag, $f_f$: friction, $f_u$: PTO
- Linear potential flow assumed → drag ($f_v$) and friction ($f_f$) omitted
  - Common simplification, despite known limitations for large-amplitude motions
:::

## Hydrostatic and Radiation Forces
:::{.smaller-text}

- Hydrostatic force/moment:

$$
f_{b} = K_{hs} \xi
$$

- Radiation force/moment from the Cummins equation [@wecsim], capturing fluid memory effects:

$$
f_r(t) = -A_\infty \ddot{\xi}(t) - \int_0^t \left[ \frac{2}{\pi}\int_0^\infty B(\omega)\cos(\omega t -\omega\tau)\,d\omega \right] \dot{\xi}(\tau)\,d\tau
$$

- $K_{hs}$: hydrostatic stiffness, $A_\infty$: infinite frequency added mass, $B(\omega)$: radiation damping
:::

## Excitation Force and Wave Spectrum

$$
f_e = A_{wave}F_e(\omega)\exp\left({i\omega t}\right)
$$

$$
S(\omega) = \frac{10\pi^5H_s^2}{T_p^4\omega^5}\exp\left(-\frac{20\pi^4}{T_p^4\omega^4}\right)
$$

- Pierson-Moskowitz spectrum [@falnes2020], defined by significant wave height $H_s$ and peak period $T_p$
- $K_{hs}$, $A_\infty$, $B(\omega)$, $F_e(\omega)$ from WEC-Sim's example oscillating surge WEC [@wecsim], matching Brodersen et al. (2022) [@Brodersen2022]

## Power Take-Off Models

- **Rigid body dynamics:** connects WEC motion to piston motion
  - Provides the PTO term $f_u$ to the WEC equation of motion
  - Simulated with Simscape Multibody, modeling the crank-rocker dynamics
- **Hydraulics:** models the hydraulic circuit and SWRO membranes
  - Relates piston motion to piston force
  - Determines permeate and brine production

## Hydraulic Circuit Models
:::{.smaller-text}
- **Basic:** builds off the Simscape model of DeGoede and Haji (2026) [@RE2026], but with:
  - The new fluid domain instead of the isothermal liquid domain
  - The new membrane model instead of a fixed osmotic pressure difference
  - Check valves instead of controlled valves for flow in/out of the piston
- **Increased resistance basic:** only difference is increased brine stream resistance
- **BRO:** adds the piston-tank and controlled valves
  - Valves switch when the piston nears the end of the tank: the empty side refills from the WEC, the full side connects to the BRO system
- **ERU:** similar to Yu and Jenne (2018) [@Yu2018], a fixed displacement brine stream motor driving a fixed displacement feed stream pump
:::
# Results

## Permeate Production and Quality

![](figs/concentration.png){fig-align="center" width="80%"}

## Recovery Ratio

![](figs/rr.png){fig-align="center" width="80%"}

## Recovery Ratio +

![](figs/rr_plus.png){fig-align="center" width="80%"}

## Brine Salt Concentration

![](figs/brine.png){fig-align="center" width="80%"}

## Fixed Osmotic Pressure

![](figs/fixedrr_plus.png){fig-align="center" width="80%"}

## References

::: {#refs style="font-size: 50%;"}
:::
