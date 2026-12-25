# Introduction

## Purpose

This document is the user guide for the Rendering libraries, a set of general-purpose .NET
packages for laying out and rendering node-and-edge diagrams. The design is inspired by the
[Eclipse Layout Kernel (ELK)](https://eclipse.dev/elk/): you describe a diagram as a graph,
a pluggable algorithm places it, and a pluggable renderer draws it — all configured through an
open, extensible property system.

The figure below shows how the pieces fit together: your application describes a graph, a layout
algorithm positions it, and a renderer draws it, with the `Abstractions` package defining the
contracts that algorithms and renderers implement.

![Rendering architecture: your application, layout algorithms, renderers, and SVG, PNG, and JPEG output](architecture.svg)

## Scope

This user guide covers:

- Installation of the packages
- The core concepts (graph, options, algorithm, layout tree, renderer)
- Basic usage: laying out a graph and rendering it to SVG, PNG, or JPEG
- Configuring layout through the open property system
- Extending the library with custom algorithms and renderers

# Continuous Compliance

This project follows the
[Continuous Compliance](https://github.com/demaconsulting/ContinuousCompliance) methodology, so
compliance evidence — requirements, justifications, a trace matrix, and quality reports — is
generated automatically on every CI run, and every requirement is linked to passing tests.

# Installation

The library is split into focused packages so consumers take only what they need:

| Package | When to install |
| --- | --- |
| `DemaConsulting.Rendering` | Always — the layout model, property system, and input graph |
| `DemaConsulting.Rendering.Abstractions` | Always — the algorithm/renderer contracts and registries |
| `DemaConsulting.Rendering.Layout` | To run the bundled algorithms and the `LayoutEngine` facade |
| `DemaConsulting.Rendering.Svg` | To render diagrams to SVG (no native dependencies) |
| `DemaConsulting.Rendering.CanvasNet` | To render diagrams to PNG or JPEG (uses CanvasNet) |

```bash
dotnet add package DemaConsulting.Rendering.Layout
dotnet add package DemaConsulting.Rendering.Svg
```

Installing a renderer or the layout package transitively brings in the model and abstractions.

## Package Contents

Each package has a focused role:

- **`DemaConsulting.Rendering`** — the layout model: the `LayoutTree` IR, the property system, and the input
  `LayoutGraph`.
- **`DemaConsulting.Rendering.Abstractions`** — the SPI: `LayoutAlgorithmBase` and `IRenderer`, the algorithm and
  renderer registries, `Theme`, and text metrics.
- **`DemaConsulting.Rendering.Layout`** — the layout algorithms: the layered pipeline, the bundled algorithms, and
  the `LayoutEngine` facade.
- **`DemaConsulting.Rendering.Svg`** — the SVG renderer, with zero external dependencies.
- **`DemaConsulting.Rendering.CanvasNet`** — the CanvasNet raster renderers (PNG and JPEG), with an embedded
  Noto Sans font.

Package dependencies form an acyclic graph: `Abstractions` and `Layout` depend on the model; `Svg` and
`CanvasNet` depend on the model and `Abstractions`; the model depends on nothing.

## Supported Frameworks

Every package targets .NET 8, 9, 10, and 11. The model, abstractions, layout, and SVG packages also target
.NET Standard 2.0 (tested on .NET Framework 4.8.1) with no external dependencies on that target, so a Roslyn
analyzer or source generator can reference them and lay out and emit SVG diagrams at compile time. The CanvasNet
raster package is deliberately excluded, because the CanvasNet package does not support .NET Standard 2.0.

# Core Concepts

- **`LayoutGraph`** — the *unplaced* input: sized `LayoutGraphNode` boxes and directed
  `LayoutGraphEdge` connections. The graph is recursive — a node may contain a nested child subgraph
  through its `Children` — so hierarchical (grouped) diagrams are expressible (see below).
- **`LayoutOptions`** — an open, property-keyed configuration bag. Options are declared as typed
  `LayoutProperty<T>` keys (see `CoreOptions`) and are attached to the whole graph or a single
  element; a free-standing `LayoutOptions` only carries the cascaded settings an algorithm passes to a
  nested scope internally.
- **`LayoutAlgorithmBase`** — the base class every layout algorithm derives from. Its `Apply(graph)`
  consumes a `LayoutGraph` (configured through the graph's own properties) and produces a placed
  `LayoutTree`. Bundled implementations are `LayeredLayoutAlgorithm` (id `"layered"`),
  `ContainmentLayoutAlgorithm` (id `"containment"`), the recursive `HierarchicalLayoutAlgorithm`
  (id `"hierarchical"`), and the auto-routing `AutoLayoutAlgorithm` (id `"auto"`).
- **`LayoutEngine`** — the batteries-included facade (in `DemaConsulting.Rendering.Layout`). One call,
  `LayoutEngine.Layout(graph)`, lays out a graph with the algorithm it declares, resolved from
  the bundled algorithms. It handles both flat and nested graphs (see *Quickstart* below).
- **`LayoutTree`** — the *placed* result: boxes with absolute coordinates and orthogonally routed
  connectors.
- **`IRenderer`** — draws a `LayoutTree` to a stream. Bundled implementations are `SvgRenderer`
  and the CanvasNet `PngRenderer` and `JpegRenderer`.

# Usage

## Quickstart

The fastest path from a graph to a rendered diagram is the `LayoutEngine` facade: describe the graph,
lay it out in one call, and render the placed tree. `LayoutEngine.Layout` lays out the graph with the
algorithm it declares and — when it declares none — defaults to the recursive `hierarchical` engine, so
the *same* call correctly handles both flat and nested graphs:

```csharp
using System.IO;
using DemaConsulting.Rendering;
using DemaConsulting.Rendering.Abstractions;
using DemaConsulting.Rendering.Layout;
using DemaConsulting.Rendering.Svg;

// 1. Describe the diagram as a graph of sized boxes and directed edges.
var graph = new LayoutGraph();
var a = graph.AddNode("a", width: 80, height: 40);
var b = graph.AddNode("b", width: 80, height: 40);
var c = graph.AddNode("c", width: 80, height: 40);
graph.AddEdge("a-b", a, b);
graph.AddEdge("b-c", b, c);

// 2. Lay it out with whatever algorithm the graph declares (default: hierarchical).
var tree = LayoutEngine.Layout(graph);

// 3. Render the placed tree to SVG.
var renderer = new SvgRenderer();
using var output = File.Create("diagram.svg");
renderer.Render(tree, new RenderOptions(Themes.Light), output);
```

Swap `SvgRenderer` for `PngRenderer` or `JpegRenderer` (from
`DemaConsulting.Rendering.CanvasNet`) to produce a raster image instead; the rest of the flow is identical.

For a flat graph the hierarchical default is **byte-for-byte identical** to the `layered` algorithm, so
the quickstart above lays the chain out exactly as the layered algorithm would — while a nested graph
(see *Describing nested (hierarchical) graphs* below) is composed automatically by the same call.

## Choosing a layout algorithm

Select an algorithm by setting `CoreOptions.Algorithm` directly on the graph; `LayoutEngine`
resolves it from the bundled algorithms. The two bundled *leaf* algorithms arrange a flat scope
differently:

- **`"layered"`** arranges nodes by their *connectivity* into ELK-style Sugiyama layers with orthogonal
  connectors — the convention for flow-like diagrams (block, state, activity).
- **`"containment"`** arranges nodes by their *reading order*, packing them into balanced rows and
  routing each edge around the packed boxes — suited to peers grouped inside a container.

```csharp
// Pick the layered algorithm explicitly.
graph.Set(CoreOptions.Algorithm, "layered");
var tree = LayoutEngine.Layout(graph);

// Or pack the same graph with the containment algorithm instead.
graph.Set(CoreOptions.Algorithm, "containment");
var packed = LayoutEngine.Layout(graph);
```

The graph is the single place to configure a layout — `LayoutGraph` is itself an `IPropertyHolder`, so
`graph.Set(CoreOptions.Algorithm, "containment")` is all it takes to select an algorithm; there is no
separate options object to keep in sync with it. If you prefer to skip the facade you can still
instantiate an algorithm directly and call `Apply` — `new LayeredLayoutAlgorithm().Apply(graph)` — but
`LayoutEngine` is the recommended
entry point because it also handles nesting.

## Describing nested (hierarchical) graphs

A `LayoutGraph` is recursive: any `LayoutGraphNode` can become a *container* by populating its
`Children` graph, so a diagram can nest groups within groups — a package holding its members, a block
holding its parts. This mirrors the ELK `ElkNode` model, where a node with children is a compound
node. The child subgraph is an ordinary `LayoutGraph`, so it offers the same `AddNode`/`AddEdge` API,
the same insertion order, and the same identifier-uniqueness — scoped to that container. Identifiers
therefore need only be unique *within their own scope* and may be reused across scopes. The `Children`
graph is created lazily, so leaf nodes cost nothing; use `HasChildren` to tell a container from a leaf.

An edge that connects nodes in *different* containers needs no special type: add an ordinary edge to
the container at (or above) the **lowest common ancestor** of its endpoints — often the root graph —
and pass the descendant nodes as its source and target. The connector is drawn from the actual nested
source node to the actual nested target node (not between the enclosing containers): it leaves and
enters those nodes perpendicular to their faces, crosses only the walls of the containers that enclose
its own endpoints, and steers around every other box and container title. The router lines the ports up
along their faces when a free lane fits both — one straight connector rather than a jog — provided the
lane keeps every arrowhead inside its face (no closer to a box corner than the marker's reach, 8 px) and
stays at least 24 px from the borders of every container it runs along; when no such lane exists the
connector is a clean Z or U instead, with legs and middle segments of at least 24 px, rather than a tiny
jog, a run hugging a container border or an arrowhead overhanging a corner. It also keeps straight
legs off both ends and before each arrowhead, crosses container borders at right angles instead of running
along them, and avoids crossing other connectors where the geometry allows it. This works at any nesting
depth, with the `auto` and `hierarchical` root algorithms alike, and the declaring graph's placement
takes such edges into account so related containers end up next to each other. An edge whose endpoint
is the container itself is still anchored on that container. Known limits: an edge between a container
and one of its own descendants cannot be drawn between two distinct boxes and is skipped, a named port
on a cross-container edge is not supported (it throws `NotSupportedException`), and an edge cannot
rearrange the inside of the one container that holds both of its endpoints.

The order of the members inside a container is chosen with the cross-container connectors in mind. After a
first layout, the hierarchical engine orders the members of each container by the position of the nodes their
cross-container connectors lead to, and keeps that order only when it strictly reduces the connector crossings
(or keeps them and shrinks the canvas), so the number of crossings no longer depends on the order in which you
add the nodes, and a layout is never worse than the first one. It costs extra layout time on dense scenes with many
containers and cross-container connectors (about 1.5 to 2 times) and does nothing for a diagram without
cross-container connectors. Known limit: connectors from many leaves to the same definition, in a dense usage
tree, can still cross the composite connectors leaving the same leaf face.

The time it takes to route the cross-container connectors of one scope is bounded. Routing every connector of a
scope with the full effort (several alternative faces per connector, re-routing passes, extra layouts of the
scope) is only affordable for scopes of a moderate size, so each scope has a deterministic work budget that counts
routing work — never time, so the result is the same on every run and platform. A scope with many connectors over
many nodes (a package of 40 cross-container connectors, say; the limit is 540 connectors times nodes) is routed at a
reduced effort: every connector still gets an orthogonal route, but without the extra searches for a better face or
fewer crossings, and without the extra layouts. A connector with no free route between its plain pair of faces is
drawn with a simple elbow that may cross boxes (about 4 percent of the connectors of the 291-connector Annex A
model). The scopes inside such a scope are drawn in the
same oversize diagram, so they are routed at the reduced effort too. A scope whose routing work reaches the hard
limit routes its remaining connectors with a simple elbow that may cross boxes. Diagrams of ordinary size are never
affected. When a scope is limited, `LayoutTree.Warnings` carries one line naming it (and none for the scopes that
only took the reduction over from it), so a tool that prints the warnings can tell the user that part of a large
diagram was routed more simply. The cost of the reduced effort grows by about three times when the connector count
doubles at the size of hundreds of connectors (measured on a synthetic package of
six folders, best of several runs on a shared machine: 40 connectors take about 0.05 s, 80 about 0.15 s, 160 about
0.4 s, 320 about 1.5 s and 640 about 5 s). That is far below the minutes a
40-connector package took before, but it is not linear: a scope of thousands of connectors is still slow. The whole
OMG Annex A SimpleVehicleModel (a scope of 87 connectors over about 370 nodes) lays out in under 2 s per general
view, and rendering all its views with `sysml2tools render --auto` takes about 13 s, of which about 8 s are loading
the model.

Anchors on one box face are kept at least 16 px apart (`MinFixedAnchorSeparation`, roughly the length of an
arrowhead) from each other and from the anchors of connectors already drawn on that face inside a
container. A short face (a 50 px box) holds only three such anchors, so when more connectors converge on it —
for example ten typing edges into one definition box — the router fills the face and wraps the rest around the
adjacent faces rather than crowding the markers together. A box that receives many connectors still reads best
when it is tall (or wide) enough for them; the layered layout grows a node for its anchors automatically.

```csharp
var graph = new LayoutGraph();

// A container node and a peer leaf node at the root scope.
var group = graph.AddNode("group", width: 200, height: 120);
var outside = graph.AddNode("outside", width: 80, height: 40);

// Nested children live in the container's own identifier scope.
var inner1 = group.Children.AddNode("child1", width: 80, height: 40);
var inner2 = group.Children.AddNode("child2", width: 80, height: 40);
group.Children.AddEdge("inner-edge", inner1, inner2);   // intra-container edge

// A cross-container edge lives at the lowest common ancestor (here the root)
// and references a descendant node inside the container. It is drawn from
// "outside" straight to "child1", not to the container's boundary.
graph.AddEdge("cross-edge", outside, inner1);

bool groupIsContainer = group.HasChildren;     // true
bool outsideIsContainer = outside.HasChildren; // false
```

Pass a graph like this to `LayoutEngine.Layout` (or the `HierarchicalLayoutAlgorithm` directly) and the
nesting is laid out for you — each container's children are placed in their own coordinate space and the
container is sized to enclose them (see *Laying out nested diagrams with the hierarchical engine* below).
The flat *leaf* algorithms (`LayeredLayoutAlgorithm`, `ContainmentLayoutAlgorithm`) read only the
top-level nodes and edges, so a flat graph lays out exactly as before and any nesting is carried
harmlessly until a hierarchical engine consumes it.

## Selecting box appearance

A `LayoutGraphNode` also carries the appearance of the box it will be placed as: `Shape` (the
`BoxShape` outline — `Rectangle`, `RoundedRectangle`, `Folder`, `Note`, or `Diamond`), `Keyword` (an optional
italicized keyword line shown above the title, e.g. `«part def»`), and `Compartments` (an ordered
list of `LayoutCompartment` feature sections, each with its own title and rows, rendered below the
title with a divider line). This is generic block-diagram notation — useful for any node-and-edge
diagram, not just SysML — and every bundled leaf algorithm plus `HierarchicalLayoutAlgorithm` copy
all three properties, unchanged, onto the placed box, so you select a node's full appearance once
on the input graph:

```csharp
var graph = new LayoutGraph();

// A folder-shaped container node.
var group = graph.AddNode("powertrain", width: 240, height: 220);
group.Label = "Powertrain";
group.Shape = BoxShape.Folder;

// A nested leaf node with a keyword and a compartment of feature rows.
var engine = group.Children.AddNode("engine", width: 160, height: 110);
engine.Label = "Engine";
engine.Keyword = "part def";
engine.Compartments = [new LayoutCompartment("ports", ["intake", "exhaust"])];
```

Only the node's `Width`/`Height` affect layout placement — a caller is responsible for sizing a node large enough to fit
its keyword line and compartment rows (see `BoxMetrics.TitleAreaHeight` and the per-compartment row heights in
`DemaConsulting.Rendering.Abstractions`); no leaf algorithm grows a box to fit compartment/child content. The one
exception is `LayeredLayoutAlgorithm`, which emits a node's `Width`/`Height` as
`max(caller-supplied, computed minimum)`, growing — never shrinking — past a caller-supplied size only far enough to
simultaneously fit the node's own title and its reserved port-label content insets
(`ContentInsetLeft/Right/Top/Bottom`); this floor exists purely to prevent a title/port-label collision the caller has
no visibility into (the insets are themselves auto-computed from port labels), and does not extend to compartment or
child sizing, which remains entirely caller/child-driven as before. The
[gallery's "Box appearance" diagram](https://github.com/demaconsulting/Rendering/blob/main/docs/gallery/README.md) shows
a complete, rendered example.

When a container node (one with `Children`) also carries a `Label`, `HierarchicalLayoutAlgorithm`
reserves a title band above its children so the label never overlaps the nested content. By default
that band is a generic fixed height, sized for a plain label with no keyword; if the container also
sets `Keyword`, or is rendered with a theme whose fonts are larger than the default assumes, set
`TitleHeight` explicitly — typically to `BoxMetrics.TitleAreaHeight(theme, hasLabel: true, hasKeyword:
group.Keyword is not null)` — so the reserved band matches what the renderer will actually draw:

```csharp
group.Keyword = "package";
group.TitleHeight = BoxMetrics.TitleAreaHeight(Themes.Light, hasLabel: true, hasKeyword: true);
```

### Refining the look with `BoxAppearance`

Beyond `Shape`, `Keyword`, and `Compartments`, a node may carry an optional `Appearance` (a
`BoxAppearance`) that refines how its box is drawn. Every member defaults to the legacy look, and
`null` (the default) is identical to `new BoxAppearance()`, so existing diagrams render exactly as
before. Every bundled leaf algorithm, the containment and hierarchical algorithms, and the `auto`
meta-algorithm copy `Appearance` unchanged onto the placed `LayoutBox`:

| Member | Values (default first) | Effect |
| --- | --- | --- |
| `OutlineStyle` | `Solid`, `Dashed`, `Dotted` | Stroke style of the outline, for every `BoxShape` |
| `NameStyle` | `null` (bold), or a `TextStyle` | Weight and slant of the name label |
| `KeywordStyle` | `null` (italic), or a `TextStyle` | Weight and slant of the keyword line |
| `FolderTitle` | `Body`, `Tab` | For a `Folder`, draw the name in the body or inside the tab |
| `CornerIcon` | `None`, `Send`, `Accept` | Small pentagon icon in the top-left of the body |

`TextStyle` pairs a `FontWeight` with a `FontStyle`; the presets `TextStyle.Regular`, `Bold`,
`Italic`, and `BoldItalic` cover the common cases. With `FolderTitle = Tab` the name is drawn
left-aligned inside the folder tab, the tab is sized to fit it, and no title band is reserved in
the body, so compartments and nested children start directly under the tab (for a container node,
`HierarchicalLayoutAlgorithm` likewise reserves no body title band unless `TitleHeight` is set
explicitly). The setting is ignored for shapes other than `Folder`. A `CornerIcon` on a folder
starts below the tab.

A compartment can also style its own title: `LayoutCompartment.TitleAlign` (`Left`, the default,
or `Center` to center the title between the box's content insets) and `TitleStyle` (`null` is bold
italic). The compartment divider line always spans the full box width:

```csharp
var package = graph.AddNode("pkg", width: 220, height: 120);
package.Label = "Vehicle";
package.Shape = BoxShape.Folder;
package.Appearance = new BoxAppearance(
    OutlineStyle: LineStyle.Dashed,
    NameStyle: TextStyle.Regular,
    FolderTitle: FolderTitlePlacement.Tab);

var action = graph.AddNode("send", width: 160, height: 60);
action.Label = "sendSignal";
action.Appearance = new BoxAppearance(CornerIcon: BoxCornerIcon.Send);
action.Compartments =
[
    new LayoutCompartment("parameters", ["signal"], TitleAlign: TextAlign.Center)
];
```

Sizing rules are unchanged: a caller still sizes each node to fit its content. The one addition is
`BoxMetrics.TitleAreaHeight(LayoutBox, Theme)`, which accounts for an in-tab folder name (such a folder counts no name
line in its body). The
[gallery's "Box appearance via the input graph" diagram](https://github.com/demaconsulting/Rendering/blob/main/docs/gallery/README.md)
shows the appearance set once on the input graph.

## Configuring layout with options

Options are set with typed keys from `CoreOptions` directly on the graph and its elements — the graph
is the single place a layout is configured. Unknown or not-yet-honored options default
harmlessly, so it is always safe to set an option even if the chosen algorithm does not yet act
on it:

```csharp
graph.Set(CoreOptions.Algorithm, "layered");
graph.Set(CoreOptions.Direction, LayoutFlowDirection.Down);   // flow the layers top-to-bottom

// Per-element overrides: any graph element is also a property holder.
a.Set(CoreOptions.NodeSpacing, 32.0);

// Minimum corridor between adjacent layers (a floor, default 70 px).
graph.Set(CoreOptions.LayerSpacing, 100.0);

// Routing style rides the same property system, mirroring ELK's elk.edgeRouting.
graph.Set(CoreOptions.EdgeRouting, EdgeRouting.Orthogonal);
```

`CoreOptions.Direction` selects the flow direction the layered algorithm arranges its layers along:
`Right` (the default) and `Left` flow the layers left-to-right and right-to-left, while `Down` and
`Up` flow them top-to-bottom and bottom-to-top — the convention for action flows and state machines. A
downward flow swaps each node's width and height before layering so layer spacing follows node height.

`CoreOptions.LayerSpacing` is the minimum width, in logical pixels, of the corridor between two adjacent
layers, as with ELK's `spacing.nodeNodeBetweenLayers`; it is honored by the `layered` algorithm (and so by
`auto` and `hierarchical`) in every flow direction, and cascades to nested containers like the other
options. It is a *floor*, not an exact gap: the corridor is the larger of your value and what the connectors need
there (their routing slots, the straight run into an end marker, and the room for end labels), so a small value
never crowds or overlaps connectors — it only stops the corridor growing beyond what the routing needs. The
default is `70.0`, the corridor width the layered engine always used, so a graph that does not set it keeps its
unlabeled corridors unchanged (a corridor that carries end labels is now the larger of the value and the label
space instead of their sum, so it can be narrower than before). Raise the value to open more room between
columns; lower it to tighten a diagram whose connectors do not need the room.

## Parallel edges and named ports

A `LayoutGraphNode` can carry a set of `LayoutGraphPort`s — named attachment points on the node's
boundary, each implementing `ILayoutConnectable` alongside the node itself, so an edge can target a
specific port instead of the node as a whole. This lets several connectors land on different, clearly
labeled locations of the same box rather than all converging on one anchor:

```csharp
var graph = new LayoutGraph();

var upstream = graph.AddNode("upstream", width: 120, height: 60);
var hub = graph.AddNode("hub", width: 120, height: 60);

var inPort = hub.Ports.AddPort("in");
inPort.ExternalLabel = "a rather long incoming data label";

graph.AddEdge("upstream-hub", upstream, inPort);
```

A port's rendered side (left, right, top, or bottom) is derived from how the algorithm routes its
connector, not from a settable `Side` property on `LayoutGraphPort` itself.

Two or more edges between the same pair of boxes are parallel edges. By default they collapse to a
single rendered connector and suppress the collapsed edges' own labels; set `MergeParallelEdges` to
`false` to keep every parallel edge as its own independently-routed, independently-labeled connector:

```csharp
graph.Set(CoreOptions.MergeParallelEdges, false);
```

Each node's `ContentInsetLeft`/`ContentInsetRight` margins (reserved so port labels never overlap the box's own content)
are auto-computed by a built-in, dependency-free heuristic driven by `CoreOptions.AssumedFontSize` — no configuration is
required. When 2 or more parallel edges sharing a face carry a midpoint label (for example `MergeParallelEdges = false`
with several labeled connectors between the same pair of boxes), the owning box's size auto-grows — never shrinks — just
enough that each label lands on its own line instead of being nudged aside to avoid overlapping an adjacent label. This
auto-grow is axis-aware and follows the flow `Direction`: for a `Right`/`Left` flow (connectors attach to the Left/Right
faces, spread vertically) the box's **height** grows to fit each label's height; for a `Down`/`Up` flow (connectors
attach to the Top/Bottom faces, spread horizontally) the box's **width** grows to fit each label's actual rendered width
instead. The
[gallery's "Parallel edges and named ports" diagrams](https://github.com/demaconsulting/Rendering/blob/main/docs/gallery/README.md)
show complete, rendered examples of preserved vs. merged parallel edges, horizontal vs. vertical port placement, and the
horizontal- vs. vertical-flow parallel-edge auto-grow behavior.

### SysML-style port glyphs and outside labels

A `LayoutGraphPort` (or a hand-built `LayoutPort`) may carry an optional `Appearance` — a `PortAppearance` — that
changes how the port is drawn. `Direction` (`In`, `Out`, `InOut`) adds an arrow inside the glyph that is
oriented for the port's face, `OutlineStyle = LineStyle.Dashed` draws the dashed outline of a reference port,
`Glyph = PortGlyph.Proxy` draws a filled proxy circle, and `LabelPlacement = PortLabelPlacement.Outward` puts the
label outside the box instead of inside it, where it can carry a full `name : Type` without growing the box.
The layered layout reserves the room an outside label needs on the corridor beside its port:

```csharp
var pump = graph.AddNode("fuelPump", width: 150, height: 70);
var inlet = pump.Ports.AddPort("in");
inlet.ExternalLabel = "in : Fuel";
inlet.Appearance = new PortAppearance(PortDirection.In, LabelPlacement: PortLabelPlacement.Outward);

var monitor = graph.AddNode("monitor", width: 150, height: 70).Ports.AddPort("state");
monitor.Appearance = new PortAppearance(PortDirection.InOut, OutlineStyle: LineStyle.Dashed);
```

A port with no `Appearance` (the default) is the legacy filled square with its label inside the box, so existing
diagrams render exactly as before. The
[gallery's "SysML ports & connection ends" diagrams](https://github.com/demaconsulting/Rendering/blob/main/docs/gallery/README.md)
show the glyphs in both flow directions, and its "SysML port glyph matrix" shows every form on every face.

### Connection end labels

An edge can carry a role name and a multiplicity at each end. Set `LayoutGraphEdge.SourceEndLabel` and
`TargetEndLabel` (a `LineEndLabel`, whose `Primary` slot is the role name drawn above a horizontal run and
`Secondary` slot is the multiplicity drawn below it), or pass the same values to the `Connection` constructor
when routing among placed boxes:

```csharp
var edge = graph.AddEdge("wheels", wheel, vehicle);
edge.SourceEndLabel = new LineEndLabel("wheels", "4 {ordered}");
edge.TargetEndLabel = new LineEndLabel("owner", "1");
edge.TargetEnd = EndMarkerStyle.FilledDiamond;
```

`ConnectorLabelPlacer.PlaceEndLabels` positions the labels beyond the end marker, clear of boxes, ports, and the
midpoint label, and both renderers draw them in the midpoint label's font with no background. A label keeps at least 4
px between its text and the end marker, its connector, port glyphs and labels, and other end labels; a marker that sits
on a port is measured from where it is painted, at the edge of the port glyph. The layered layout reserves room for them
beside the end; an edge without end labels is unchanged, and when parallel edges are merged into one connector their end
labels are dropped, as the merged line has no single end to describe. Connectors that `ConnectorRouter` routes across
container boundaries do not reserve extra room for end labels.

## Boundary (delegation) ports

A *boundary (delegation) port* is a named port on a **container** node that relays a connection from
outside the container into its nested children. It carries two independent, optional labels — an
`ExternalLabel` and an `InternalLabel` — and the hierarchical engine reconciles both onto one shared
physical anchor on the container boundary: the external label reads outward (away from the container)
and the internal label reads inward (into the container's interior). A port is recognized as a boundary
port purely structurally, when an edge *inside the container's own child scope* references it — the
inward delegation edge is the signal:

```csharp
var graph = new LayoutGraph();

// A sibling node and a container node.
var sensor = graph.AddNode("sensor", width: 120, height: 50);
sensor.Label = "Sensor";
var controller = graph.AddNode("controller", width: 10, height: 10); // grows to fit its children
controller.Label = "Controller";

// One boundary port carrying BOTH labels.
var command = controller.Ports.AddPort("command");
command.ExternalLabel = "command"; // rendered outward
command.InternalLabel = "dispatch"; // rendered inward

// Nested children the port delegates to.
var driver = controller.Children.AddNode("driver", width: 120, height: 50);
var logger = controller.Children.AddNode("logger", width: 120, height: 50);

// The external approach edge lives in the root scope (sibling to the port).
graph.AddEdge("sensor-command", sensor, command);

// The internal delegation edges live inside the container's own child scope; two of
// them exercise internal fan-out onto the one shared anchor.
controller.Children.AddEdge("command-driver", command, driver);
controller.Children.AddEdge("command-logger", command, logger);
```

The engine emits exactly one `LayoutPort` anchor for the boundary port, carrying both labels, with the external approach
edge and every internal delegation edge reaching that one anchor. External fan-out (several sibling approach edges) and
internal fan-out (several internal delegation edges) are both consolidated onto the single shared anchor. The
[gallery's "Boundary and delegation ports" diagrams](https://github.com/demaconsulting/Rendering/blob/main/docs/gallery/README.md)
show complete, rendered horizontal- and vertical-flow examples, including both fan-out directions.

## Option cascading

Every well-known option cascades: it can be set on the root `LayoutGraph` (the whole graph's own scope),
on a node, or on a container node's `Children` graph, and
each scope's own explicit value wins over its parent's, falling back to the option's declared default
only when no scope in the chain sets it. This is nearest-ancestor-wins resolution, not first-set-wins:
a deeper, more specific override always takes precedence over one set higher in the tree.

```csharp
var graph = new LayoutGraph();
graph.Set(CoreOptions.Direction, LayoutFlowDirection.Right);   // root default: flow rightward

var pipeline = graph.AddNode("pipeline", 10, 10);

// A container's own children graph may override an option for everything nested inside it...
pipeline.Children.Set(CoreOptions.Direction, LayoutFlowDirection.Down);
var validate = pipeline.Children.AddNode("validate", 80, 40);
var nested = pipeline.Children.AddNode("nested", 10, 10);   // sets nothing: inherits Down from pipeline

// ...and a deeper scope's own override still wins over an inherited ancestor value.
nested.Children.Set(CoreOptions.Direction, LayoutFlowDirection.Right);
```

Here `validate`'s siblings inherit `pipeline.Children`'s `Down` override (the nearest ancestor that set
one), while `nested`'s own children flow `Right` again, because `nested.Children`'s own explicit
override is nearer than `pipeline.Children`'s. `HierarchicalLayoutAlgorithm` builds this per-scope
resolution automatically for every nested container using `PropertyHolder.OverlayOnto`; an algorithm
applied directly to a single flat graph resolves the same way against the graph's own settings.

## Routing connectors among placed boxes

When you have already positioned some boxes yourself — for example a free-form or containment layout
produced outside the layered algorithm — `ConnectorRouter` draws the connectors between them. Each
`Connection` names a source and target `LayoutBox`; the router picks anchors on the faces the two
boxes present to each other, steers around every other box, and returns one routed `LayoutLine` per
connection carrying your requested arrowhead, line style, and label. The routing style follows the
same `EdgeRouting` vocabulary as `CoreOptions.EdgeRouting` (today `Orthogonal`):

```csharp
// Three already-placed boxes; the connector from A to B must avoid M.
var a = new LayoutBox(0, 0, 80, 40, "A", 0, BoxShape.Rectangle, [], []);
var m = new LayoutBox(140, -10, 60, 80, "M", 0, BoxShape.Rectangle, [], []);
var b = new LayoutBox(260, 0, 80, 40, "B", 0, BoxShape.Rectangle, [], []);
var boxes = new[] { a, m, b };

var connections = new[]
{
    new Connection(a, b, EndMarkerStyle.FilledArrow),
    new Connection(a, m, EndMarkerStyle.HollowDiamond, LineStyle.Dashed, "owns"),
};

// Default options route orthogonally with a 12px clearance; override Clearance to widen the gap.
var lines = ConnectorRouter.Route(boxes, connections, new ConnectorRouteOptions());

// Drop the placed boxes and routed connectors into a LayoutTree for any renderer.
var nodes = new List<LayoutNode>();
nodes.AddRange(boxes);
nodes.AddRange(lines);
var tree = new LayoutTree(360, 80, nodes);
```

For folder-shaped boxes, `FolderTabWidth` and `FolderTabHeight` may be supplied together or
individually on each `LayoutBox`. If one value is omitted, `ConnectorRouter` falls back the
missing dimension before choosing anchors so routes still avoid the tab strip and land on the
recessed body top that the renderers draw.

## Notation primitives: edge ends, badges, lifelines, bands

The `LayoutTree` primitives are generic diagram vocabulary with no SysML knowledge, yet they are
rich enough for a SysML v2 view to reproduce the standard graphical notation. Setting an end marker
on a `LayoutLine` (via `SourceEnd` or `TargetEnd`), or on a `LayoutGraphEdge` (via `TargetEnd`),
selects one of these glyphs:

| `EndMarkerStyle` | Glyph | Typical SysML v2 meaning |
| --- | --- | --- |
| `HollowTriangle` | Hollow closed triangle | Specialization, subsetting |
| `HollowTriangleCrossbar` | Hollow triangle followed by a bar behind its base | Redefinition |
| `HollowTriangleTwoDots` | Hollow triangle plus two dots behind its base | Feature typing |
| `HollowTriangleFourDots` | Hollow triangle plus a 2x2 grid of dots | Reference subsetting |
| `CircledPlus` | Circle containing a plus sign | Owned membership |
| `HollowDiamond` | Hollow diamond | Shared aggregation |
| `FilledDiamond` | Filled diamond | Composition |
| `Circle` | Circle | Circle end |
| `OpenChevron`, `FilledArrow` | Open or filled arrowhead | Flow, succession |

The meanings are conventions of the consuming notation; the renderers draw only the glyph. Every marker
tip lands exactly on the line endpoint, which a router or layout places on the box boundary, so a tip meets
the target's border instead of poking into its interior; both renderers do this identically (the glyph is
moved back by half the marker stroke width scaled by the corner angle, see `NotationMetrics.TipRetraction`),
and a marker whose line ends on a port is drawn up to the port square's outer edge, not under it. The
dotted and circled glyphs were added after the original set, so the older markers keep their
ordinal values; the new SVG definitions are written only when a line uses them. The redefinition
glyph now follows the SysML v2 notation, with the bar on the line side of the triangle base and a
small gap between them (it used to sit against the triangle apex), so its marker is longer than a
plain triangle's. An SVG marker at the *start* of a line (`SourceEnd`) now uses a mirrored
definition so that the glyph points outward from the line start, matching `TargetEnd`; earlier
versions drew a source-end glyph pointing into the line, which was a defect and is corrected.

A decorated edge that goes through the layered layout must set `LayoutGraphEdge.TargetEnd`: the
layout uses it to give every edge a clear final approach, including edges that the algorithm routes
backwards around a cycle through a wrap-around corridor. Without it the layout cannot know the
decoration, and a wide marker such as an open chevron can crowd the corner of a back edge. Edges
with no decoration keep the original approach, so existing diagrams are unchanged. Edge labels are
placed so that their background does not cut through box borders.

`BoxShape.Diamond` draws a node as a rhombus through the four edge midpoints (a decision or merge node), and
connectors to or from it start and end on the diamond's outline rather than on its bounding box, leaving each
corner along the axis. Separately, where several connectors share one face of a box, the layered layout now
slides their ports so the two ends of an edge line up whenever both faces allow it, giving a straight final run
into the marker; a residual step is never shorter than a marker is long. `BoxShape.Diamond` is opt-in (set the
shape). Port alignment is on by default and changes existing output wherever connectors that share a face used to
step sideways next to their marker. When several connectors end on one diamond face the diamond grows so their end
markers stay a marker width plus 4 px apart.

Other primitives follow the same pattern of optional, default-preserving members:

| Primitive | Member | Effect |
| --- | --- | --- |
| `LayoutBadge` | `ThickHorizontalBar`, `ThickVerticalBar` | Filled bar (fork/join); `Size` is the full length |
| `LayoutBadge` | `Thickness` | Bar thickness; `null` uses the default notation thickness |
| `LayoutBadge` | `CrossedCircle` | Circle crossed by an X whose arms end on the circle (terminate) |
| `LayoutLifeline` | `Keyword` | A keyword line above the label in the header |
| `LayoutLifeline` | `HeaderShape`, `HeaderCornerRadius` | Rectangular or rounded header |
| `LayoutLifeline` | `HeaderAppearance` | Header outline style and label style (a `BoxAppearance`) |
| `LayoutBand` | `OutlineStyle` | `Dashed` or `Dotted` swim-lane outline instead of solid |

Size a lifeline header that carries a keyword with `BoxMetrics.LifelineHeaderHeight(theme,
hasKeyword: true)`, which adds one text line. Both renderers draw every end marker at the same
size: the notation size times the theme stroke width (`NotationMetrics.MarkerScale`, 1.5 for the
built-in light and dark themes), so a PNG marker is exactly as large as its SVG counterpart. Use
`NotationMetrics.RenderedAlongLineLength` when you need the length a marker actually occupies, for
example to reserve a straight final approach before it. Raster output made with an earlier version
drew markers at two thirds of this size, so rasterized diagrams with arrowheads look slightly different.

## Packing boxes into a container

When you want to arrange peer boxes inside a container — the members of a package, the contents of a
folder — and their reading order rather than their connectivity drives the layout, `ContainmentLayout`
packs them into rows within a width budget. It returns the same boxes repositioned to their packed
coordinates (relative to the region origin) plus the size of the container that encloses them, so you
can size the parent box to fit. Only each child's width and height affect placement; every other field
is carried through unchanged:

```csharp
// Three already-sized boxes to arrange inside a container.
var boxes = new[]
{
    new LayoutBox(0, 0, 80, 40, "A", 0, BoxShape.Rectangle, [], []),
    new LayoutBox(0, 0, 120, 40, "B", 0, BoxShape.Rectangle, [], []),
    new LayoutBox(0, 0, 60, 40, "C", 0, BoxShape.Rectangle, [], []),
};

// Pack into rows no wider than 200px of content; gaps and padding use sensible defaults.
var result = ContainmentLayout.Pack(boxes, new ContainmentOptions(MaxContentWidth: 200));

// Wrap the packed children in a container sized to the returned region.
var container = new LayoutBox(
    0, 0, result.Width, result.Height, "Group", 0, BoxShape.Folder, [], result.Children);
```

## Laying out a graph with the containment algorithm

When your diagram's elements group as peers whose reading order — not their connectivity — drives the
layout, select the bundled `ContainmentLayoutAlgorithm` (id `"containment"`) instead of the layered
algorithm. It packs the graph's top-level nodes into rows within a balanced content width, then routes
each edge around the packed boxes with the selected `EdgeRouting` style. Like the layered algorithm it
is deterministic and order-preserving, produces one placed box per node and one routed connector per
edge, and is selected the same way — so it is a drop-in alternative that changes no other code:

```csharp
// Describe the diagram as a graph of peer boxes joined by a few edges.
var graph = new LayoutGraph();
var a = graph.AddNode("a", width: 80, height: 40);
var b = graph.AddNode("b", width: 80, height: 40);
var c = graph.AddNode("c", width: 80, height: 40);
a.Label = "A";
b.Label = "B";
c.Label = "C";
var ab = graph.AddEdge("a-b", a, b);
ab.TargetEnd = EndMarkerStyle.FilledArrow;
graph.AddEdge("a-c", a, c);

// Pack the nodes into rows and route the edges around them.
graph.Set(CoreOptions.Algorithm, "containment");
var tree = LayoutEngine.Layout(graph);

// Render the placed tree with any renderer.
var renderer = new SvgRenderer();
using var output = File.Create("containment.svg");
renderer.Render(tree, new RenderOptions(Themes.Light), output);
```

## Laying out nested diagrams with the hierarchical engine

When your diagram nests groups within groups — a package holding its members, a block holding its
parts — select the bundled `HierarchicalLayoutAlgorithm` (id `"hierarchical"`) — which is also what
`LayoutEngine` uses by default. It is the recursive layout engine: it lays out each container's
`Children` in their own coordinate space, sizes the container to enclose them, and composes every
sub-layout into one placed tree. It does not place boxes itself; it delegates each scope to a *leaf*
algorithm chosen with `CoreOptions.Algorithm` — the root inherits the graph's own declared algorithm
(default `"layered"`), and any container can override it. A graph with no containers is laid out exactly
as the selected leaf algorithm would lay it out, so the engine is a safe drop-in.

A container is sized to its content: the border keeps 12 px from its children (16.4 px on a side where a
connector with an arrowhead or other end marker enters, so the marker never touches the border) plus the title
band, instead of the extra 20 px of padding earlier versions kept. The engine only keeps this tighter container
when the routes inside and around it are no worse than with the former, roomier container (crossings, bends,
hairpins, closely parallel runs and connector length are compared); where tightening would worsen the routes
(for example, deeply nested packages with many parallel connectors) the container keeps its former room, so a
compact layout never costs readability. The canvas hugs the drawn content, keeping 20 px (12 px for a
containment leaf) between the content and each canvas edge in every flow direction.

```csharp
// A container laid out "layered", packed by a "containment" root, plus a sibling leaf.
var graph = new LayoutGraph();
var group = graph.AddNode("group", width: 10, height: 10);
group.Label = "Group";
group.Set(CoreOptions.Algorithm, "layered");            // this container lays its children out layered
var c1 = group.Children.AddNode("c1", width: 80, height: 40);
var c2 = group.Children.AddNode("c2", width: 80, height: 40);
group.Children.AddEdge("c1-c2", c1, c2);                // intra-container edge
graph.AddNode("outside", width: 80, height: 40);        // a sibling leaf at the root
graph.Set(CoreOptions.Algorithm, "containment");        // the root packs with the containment algorithm

// Pack the root with the containment algorithm; the container recurses with its own algorithm.
var tree = LayoutEngine.Layout(graph);

// Render the composed tree with any renderer.
var renderer = new SvgRenderer();
using var output = File.Create("nested.svg");
renderer.Render(tree, new RenderOptions(Themes.Light), output);
```

## Laying out a graph of unknown shape with the auto meta-algorithm

When a diagram's shape is not known in advance — a mixture of connected clusters, nested containers,
and unrelated singleton nodes, or a graph assembled programmatically from independent pieces — select
the bundled `AutoLayoutAlgorithm` (id `"auto"`) instead of choosing a leaf algorithm by hand. It splits
the graph into its connected top-level components, routes each component to whichever bundled leaf
algorithm best suits its shape (`hierarchical` for any component with a container node, `layered` for
a connected cluster, `containment` for the shared bucket of childless, edgeless singletons), lays each
piece out independently, and packs the results into one combined canvas:

```csharp
// A connected cluster plus two unrelated singleton boxes.
var graph = new LayoutGraph();
var a = graph.AddNode("a", width: 80, height: 40);
var b = graph.AddNode("b", width: 80, height: 40);
graph.AddEdge("a-b", a, b);
graph.AddNode("solo1", width: 80, height: 40);
graph.AddNode("solo2", width: 80, height: 40);

// The cluster routes to "layered"; the two singletons pack together via "containment".
graph.Set(CoreOptions.Algorithm, "auto");
var tree = LayoutEngine.Layout(graph);

// Render the composed tree with any renderer.
var renderer = new SvgRenderer();
using var output = File.Create("auto.svg");
renderer.Render(tree, new RenderOptions(Themes.Light), output);
```

For a graph that is already a single, fully (or mostly) connected component (the common case), `"auto"`
delegates directly to the equivalent leaf algorithm with no splitting or copying cost, so it is a safe
default even when you are not sure a graph is disconnected. When a graph is split, every node's, port's and
edge's own options (for example a per-node `CoreOptions.Algorithm` or `Direction` on a container) and the options
set on a container's `Children` graph are carried onto the copy, so a container is laid out the same way
whether or not an unrelated node beside it forces the split.

The pieces are packed into the free space they leave: isolated nodes beside a tall cluster fill the empty area
next to it (or tuck into a hole of the packed clusters) instead of forming another row below it, so a mixture of one
tall cluster and several isolated nodes has a markedly smaller canvas than a plain row-by-row packing. The packing
keeps the order of your nodes, never overlaps pieces, and is only used when the resulting canvas is strictly
smaller than the row-by-row one.

### Algorithm capabilities at a glance

The four bundled algorithms differ in which layout concerns they handle. The two matrices below record,
for each concern, whether an algorithm supports it (`Yes`), does not (`No`), supports it only in
specific conditions (`Partial`), or deliberately leaves it to a different layer of the pipeline
(`N/A by design`). The one-line reason in each cell names the mechanism; the notes after the tables
expand the cells that carry a condition. The matrix is split across two tables — the leaf algorithms
first, then `hierarchical` and `auto` — purely so each row stays readable. Every cell was verified
against the current source.

`auto` implements none of these concerns itself: it splits the graph into connected components, routes
each to a bundled leaf algorithm (`hierarchical` for a component containing a container node, `layered`
for a connected cluster, `containment` for the shared bucket of edgeless singletons), and packs the
results. Each `auto` cell therefore reads `Yes, via delegation` — it exposes exactly the capability
(or the absence of one) of whichever leaf `AutoLayoutAlgorithm`'s routing rule assigns to a component,
never a capability of its own.

| Concern | `layered` | `containment` |
| --- | --- | --- |
| Horizontal gap widening (edge count) | Yes — BK inter-layer corridor | Yes — Task 1 same-row pairs |
| Vertical gap widening (edge count) | Partial — only TB/BT flow | No — out of scope by design |
| Container auto-expansion | N/A by design — flat leaf | N/A by design — flat leaf |
| Port/label space reservation | Yes — PortDistributor reserve | No — leaf boxes only |
| Direction/orientation support | Yes — `CoreOptions.Direction` | No — reading order only |
| Connectivity/component awareness | Yes — Sugiyama layering | No — reading order only |
| Aspect-ratio/canvas-shape targeting | Partial — multi-component only | Yes — 4:3 heuristic |
| Nested/recursive containment | No — children opaque | No — children opaque |

| Concern | `hierarchical` | `auto` |
| --- | --- | --- |
| Horizontal gap widening (edge count) | Yes — Task 2 sibling gap | Yes, via delegation |
| Vertical gap widening (edge count) | No — deferred, out of scope | Yes, via delegation |
| Container auto-expansion | Yes — cascading sizing | Yes, via delegation |
| Port/label space reservation | Yes — via `layered` leaf | Yes, via delegation |
| Direction/orientation support | Yes — per-scope cascade | Yes, via delegation |
| Connectivity/component awareness | Yes — leaf plus routing | Yes, via delegation |
| Aspect-ratio/canvas-shape targeting | Partial — via leaf/packer | Yes, via delegation |
| Nested/recursive containment | Yes — defining feature | Yes, via delegation |

Notes on the conditional cells:

- **`layered`, vertical gap widening — Partial.** `BrandesKopfPlacer` widens the corridor *between
  adjacent layers* to `2·ConnectorClearance + (n − 1)·EdgeSpacing` for a fan of `n` edges, exactly the
  formula the containment and hierarchical passes now reuse. That corridor is horizontal under the
  default left-to-right flow and only becomes a vertical gap under a top-to-bottom or bottom-to-top
  `Direction`; the perpendicular within-layer spacing is always a fixed node spacing, never widened by
  edge count.
- **`layered`, aspect-ratio targeting — Partial.** A single connected graph has no aspect target — its
  dimensions follow from its layers. Only when `layered` packs *several disconnected components* does
  its `ComponentPacker` bias the arrangement toward a target aspect (≈ 1.25).
- **`hierarchical`, aspect-ratio targeting — Partial.** `hierarchical` has no aspect target of its own;
  each scope inherits whatever its leaf algorithm targets (`containment`'s 4:3, or `layered`'s
  multi-component bias), and a container grows to fit its children rather than to a shape goal.
- **`hierarchical`, port/label and connectivity — Yes via the leaf.** Each scope is laid out by a leaf
  algorithm (`layered` by default), so it inherits that leaf's port reservation and connectivity
  awareness; selecting `containment` as the per-scope leaf would inherit that algorithm's `No` instead.

**Caveat on the `auto` row.** Because `auto` delegates every concern, its correctness on any row is
contingent on the leaf algorithm it routes a component to: an `auto` cell reads `Yes, via delegation`
to mean "faithfully inherits the delegated leaf's behavior", not "implemented by `auto`". Where the
delegated leaves do not provide a capability — as in the vertical-gap-widening row, which no leaf
widens on that axis today — `auto` does not provide it either, and the guarantee is only as strong as
the leaf's. The `containment` column's two `N/A by design` rows (container auto-expansion) are never
reached through `auto`: `AutoLayoutAlgorithm` routes any component that owns a container to
`hierarchical`, so `containment` only ever sees the flat singleton bucket, making those rows
structurally unreachable via `auto`'s dispatch rather than a capability `auto` would ever need from
that leaf. Finally, the two edge-count gap-widening rows (horizontal and vertical) became a *real,
verified* delegated guarantee only after this project extended `containment` (Task 1) and
`hierarchical` (Task 2) with the shared corridor-width formula; before that work, an `auto` graph
routed to those leaves fanned parallel connectors through an un-widened channel, so the "Yes, via
delegation" in the horizontal row now rests on a guarantee that the leaves actually keep.

### When to deviate from auto and select an algorithm directly

`auto` is the right default whenever a diagram's shape is not known in advance, but a caller who knows
the shape can select a leaf algorithm directly to get a specific result `auto`'s dispatch would not
choose:

- **Select `layered` directly** for a graph whose top-level nodes share a rank yet are *not* connected
  into one component — for example several independent flows you want laid out on shared layers in one
  coordinated pass. `auto` would split those disconnected components apart and pack them as separate
  blocks; calling `layered` yourself keeps them on common layers and lets you force a specific
  `Direction`.
- **Select `containment` directly** for a known-flat set of peer boxes when you want the packed grid to
  target an aspect-ratio/canvas shape (its 4:3 heuristic) rather than a connectivity-driven arrangement
  — placement then follows reading order and box area, not edges.
- **Select `hierarchical` directly** for a graph with nested containers when you need explicit control
  over container sizing and recursion — for example to cascade a non-default per-scope leaf algorithm,
  which `auto` never does because it always applies `hierarchical`'s own default leaf resolution.

For the exact per-component routing rule `auto` applies — which component goes to which leaf — see the
auto-routing meta-algorithm's design documentation. `auto` remains the recommended default, but it is
not a substitute for understanding the output shape you want: when you already know a graph is a shared-rank
disconnected set, a flat peer grid, or an explicitly sized nested hierarchy, selecting the leaf
algorithm directly gives a result `auto`'s shape-agnostic dispatch is not designed to produce.

## Selecting algorithms and renderers by registry

For applications that choose an algorithm or output format at run time, register the
implementations once and resolve them by id, media type, or output file extension. The bundled
algorithms already have a factory — `LayoutAlgorithms.CreateDefaultRegistry()` returns a registry with
`layered`, `containment`, `hierarchical`, and `auto` pre-registered — so you only assemble a registry
by hand when you want to add custom algorithms:

```csharp
// Shortcut: a registry with the four bundled algorithms already registered.
var algorithms = LayoutAlgorithms.CreateDefaultRegistry();
algorithms.Register(new MyTreeLayoutAlgorithm()); // extend it with your own

var renderers = new RendererRegistry();
renderers.Register(new SvgRenderer());
renderers.Register(new PngRenderer());
renderers.Register(new JpegRenderer());

// Resolve and apply an algorithm by id (or hand the registry to LayoutEngine.Layout).
var algorithm = algorithms.Resolve(graph.Get(CoreOptions.Algorithm)); // e.g. "layered"
var tree = algorithm.Apply(graph);

// Resolve the renderer directly from the desired output filename's extension.
var outputPath = "diagram.png";
var renderer = renderers.ResolveByExtension(Path.GetExtension(outputPath));
using var output = File.Create(outputPath);
renderer.Render(tree, new RenderOptions(Themes.Light), output);
```

`LayoutEngine.Layout(graph, registry)` accepts a custom registry directly, so you can keep the
one-call convenience while resolving against your own set of algorithms.

# Gallery

A browsable gallery (the `README.md` document under `docs/gallery/`) showcases what the library can
produce: a layered diagram, a containment-packed diagram, a hierarchical nested diagram with a
cross-container edge, edges between nodes nested at different depths of separate folders (under both the
`auto` and `hierarchical` root algorithms), auto-routed diagrams mixing clusters/containers/singletons,
orthogonal edge
routing around an obstacle, the three built-in themes on one diagram, SysML-style notation primitives
(every relationship end marker plus dashed, centered, in-tab, icon, badge, lifeline, and band
primitives), box appearance set once on the input graph, a back-edge entry-approach regression, and
both the SVG and PNG output paths. Every image is generated by the
`DemaConsulting.Rendering.Gallery` test project directly from the public API, so the gallery doubles
as an end-to-end rendering smoke test that runs on every build.

To regenerate the committed gallery under `docs/gallery/` — the images and the `README.md` index —
run the following from the repository root:

```pwsh
pwsh ./gallery.ps1
```

The script points the `RENDERING_GALLERY_DIR` environment variable at `docs/gallery/` and runs only
the gallery project. On an ordinary build the same facts render to a throwaway directory and simply
assert that each image is valid, so the gallery never dirties the repository during normal testing.

# Extending the Library

The library is open for extension without modifying existing code:

- **New layout algorithms** (for example tree, force, or packing layouts) derive from
  `LayoutAlgorithmBase` (overriding `Id` and `ApplyCore`) and are registered under a new id.
  Consumers select them via
  `CoreOptions.Algorithm`.
- **New output formats** implement `IRenderer` with a distinct `MediaType` and file extensions and
  register alongside the bundled SVG, PNG, and JPEG renderers.
- **New configuration options** are introduced by declaring additional `LayoutProperty<T>` keys.
  Because options travel in an open property bag, adding a key never changes an existing method
  signature.

# References

- [REF-1] Continuous Compliance Methodology (<https://github.com/demaconsulting/ContinuousCompliance>)
- [REF-2] Eclipse Layout Kernel (<https://eclipse.dev/elk/>)
