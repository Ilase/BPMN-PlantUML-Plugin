# BPMN PlantUML Plugin

Lightweight stdlib-style BPMN macro library for PlantUML.

The goal of this repository is to provide a BPMN-focused include that can be:

- included locally from a checked-out folder;
- published on your PlantUML server and connected via URL;
- installed into a PlantUML stdlib folder and used with `!include <bpmn/BPMN>`.

## Usage

### 1. Local include

```plantuml
@startuml
!include ./BPMN.puml

StartEvent(start, "Start")
UserTask(task_a, "Review request")
EndEvent(done, "Done")

Flow(start, task_a)
Flow(task_a, done)
@enduml
```

### 2. Include from your server

```plantuml
@startuml
!include https://your-server.example/plantuml/bpmn/BPMN.puml

StartEvent(start, "Start")
Task(step1, "Do work")
EndEvent(done, "Done")

Flow(start, step1)
Flow(step1, done)
@enduml
```

### 3. Stdlib-like include

If you copy the `bpmn/` directory into PlantUML stdlib path, you can use:

```plantuml
@startuml
!include <bpmn/BPMN>

StartEvent(start, "Start")
ServiceTask(api, "Call service")
EndEvent(done, "Done")

Flow(start, api)
Flow(api, done)
@enduml
```

The library enables orthogonal connectors by default with `skinparam linetype ortho`, so control and message flows prefer right-angle routing instead of curved lines.

For diagrams with responsibility lanes:

- use `Lane(...)` to define the acting entity or role;
- connect steps inside the same lane mainly with `Flow_R(...)`;
- use `Flow_D(...)`, `MessageFlow(...)`, or related helpers for transitions between lanes.
- if a lane-based diagram starts drifting horizontally, use `LaneAlign(upper, lower)` to pin related elements into the same visual column.

If you need lane bands to visually touch each other in exported SVG, render first and then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\compact-lanes.ps1 -InputSvg .\diagram.svg
```

This post-processes direct `Lane` sections inside each `Pool` and extends their SVG bounds so adjacent lane backgrounds share a common border with no visual gap.

## Public API

### Events

- `StartEvent(alias, label="Start", descr="", tags="", link="")`
- `IntermediateEvent(alias, label, descr="", tags="", link="")`
- `BoundaryEvent(alias, label, descr="", tags="", link="")`
- `EndEvent(alias, label="End", descr="", tags="", link="")`

### Activities

- `Task(alias, label, descr="", tags="", link="")`
- `UserTask(alias, label, descr="", tags="", link="")`
- `ServiceTask(alias, label, descr="", tags="", link="")`
- `ManualTask(alias, label, descr="", tags="", link="")`
- `ScriptTask(alias, label, descr="", tags="", link="")`
- `BusinessRuleTask(alias, label, descr="", tags="", link="")`
- `SubProcess(alias, label, descr="", tags="", link="")`
- `CallActivity(alias, label, descr="", tags="", link="")`

### Gateways

- `ExclusiveGateway(alias, label="XOR", descr="", tags="", link="")`
- `ParallelGateway(alias, label="+", descr="", tags="", link="")`
- `InclusiveGateway(alias, label="O", descr="", tags="", link="")`
- `EventGateway(alias, label="Event", descr="", tags="", link="")`

### Collaboration structure

- `Pool(alias, label, tags="", link="", descr="")`
- `Lane(alias, label, tags="", link="", descr="")`
- `EndPool()`
- `EndLane()`

### Connections

- `Flow(from, to, label="", techn="", tags="", link="")`
- `Flow_R(from, to, label="", techn="", tags="", link="")`
- `Flow_L(from, to, label="", techn="", tags="", link="")`
- `Flow_U(from, to, label="", techn="", tags="", link="")`
- `Flow_D(from, to, label="", techn="", tags="", link="")`
- `MessageFlow(from, to, label="", techn="", tags="", link="")`
- `MessageFlow_R(from, to, label="", techn="", tags="", link="")`
- `MessageFlow_L(from, to, label="", techn="", tags="", link="")`
- `Association(from, to, label="", techn="", tags="", link="")`
- `LaneAlign(upper, lower)`

### Helpers

- `BPMN_TITLE(title)`
- `BPMN_NEWPAGE(title="")`
- `BPMN_SET_TASK_COLORS(bg, border)`
- `BPMN_SET_POOL_COLORS(bg, border)`
- `BPMN_LEGEND()`
- `NoteFor(alias, text)`

## Layout model

This first version intentionally follows the spirit of `C4-PlantUML`: a human-friendly macro layer on top of native PlantUML primitives.

Important limitations of the current implementation:

- this is a macro library, not a dedicated PlantUML parser extension;
- BPMN semantics are represented visually, but validation is not performed;
- pools and lanes are implemented as nested package/rectangle zones, so the visual result is close to BPMN but not a pixel-perfect clone of dedicated BPMN tools;
- tags and links are reserved in the API for compatibility, but are not fully used yet.

## Repository layout

```text
.
├── BPMN.puml
├── README.md
├── scripts/
│   └── compact-lanes.ps1
├── bpmn/
│   └── BPMN.puml
├── tests/
│   ├── fixtures/
│   │   └── stacked-lanes.puml
│   └── run-lane-tests.ps1
└── examples/
    ├── basic-process.puml
    ├── collaboration.puml
    ├── contract-approval-lanes.puml
    ├── incident-handoff.puml
    └── onboarding-multi-role.puml
```

## Inspiration

The structure and include strategy were designed after:

- PlantUML stdlib: https://github.com/plantuml/plantuml-stdlib
- C4-PlantUML: https://github.com/plantuml-stdlib/C4-PlantUML
