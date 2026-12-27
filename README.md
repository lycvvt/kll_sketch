# `kll_sketch`

[![CI](https://github.com/lycvvt/kll_sketch/actions/workflows/ci.yml/badge.svg)](https://github.com/lycvvt/kll_sketch/actions/workflows/ci.yml)
[![mooncakes.io](https://img.shields.io/badge/mooncakes.io-lycvvt%2Fkll__sketch-orange.svg)](https://mooncakes.io/docs/lycvvt/kll_sketch)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](LICENSE)

A pure MoonBit (`>= 1.0.0-rc3`) implementation of the **Apache DataSketches KLL Quantiles Sketch** (`KllDoublesSketch`, `KllFloatsSketch`, and `KllLongsSketch`), with full binary wire-format compatibility against `apache/datasketches-java`.

## Features

- **Three numerical sketch types**:
  - `KllDoublesSketch` (`Double`, IEEE-754 64-bit)
  - `KllFloatsSketch` (`Float`, IEEE-754 32-bit)
  - `KllLongsSketch` (`Int64`, 64-bit signed integer)
- **Complete KLL streaming & merge semantics**:
  - Configurable `k` in `[8, 65535]` (default `k = 200`, `m = 8`), rejecting out-of-range parameters immediately.
  - Lazy hierarchical level compaction with unbiased odd/even halving and exact `min`/`max`/`n` invariants.
  - Floating-point `NaN` values are ignored on update; `-0.0`/`+0.0`, `±Infinity`, and `Int64` extremes (`MIN_VALUE`/`MAX_VALUE`) are handled accurately.
  - Safe merging (`merge`, `merge_all`) across equal or different `k` values (maintaining dynamic `min_k`), keeping source sketches immutable and rejecting self-merge.
  - Downsampling (`down_sample(new_k)`), deep copy (`copy`), deterministic seeded constructors (`new_with_seed`), weighted item iteration (`iter_weighted`), sorted-view inspection (`get_sorted_view`), and pre-sizing bounds (`max_serialized_size_bytes`).
  - Single-item (`update`), batch vector (`update_all`, `update_slice`), and weighted (`update_weighted`) updates.
- **DataSketches-aligned quantile & distribution queries**:
  - `get_quantile` / `get_quantiles` / `get_median` / `get_percentile` (with `equally_spaced_ranks` helper)
  - `get_rank` / `get_ranks`
  - `get_pmf` / `get_cdf` (with `evenly_spaced_doubles`, `evenly_spaced_floats`, and `evenly_log_spaced` split-point generators)
  - `get_partition_boundaries` returning `PartitionBoundaries[T]` for equal-weight distributed range partitioning
  - Full support for both `SearchCriteria::Inclusive` and `SearchCriteria::Exclusive`.
  - Error bounds (`get_normalized_rank_error`, `get_k_from_epsilon`, `get_rank_lower_bound`, `get_rank_upper_bound`, `get_quantile_lower_bound`, `get_quantile_upper_bound`).
- **Cross-language compact binary SerDe (Little-Endian)**:
  - Decodes and encodes all compact DataSketches KLL wire shapes:
    1. **Compact Empty**: `preInts = 2`, `serVer = 1`, `EMPTY` flag (8 bytes)
    2. **Compact Single-Item**: `preInts = 2`, `serVer = 2`, `SINGLE_ITEM` flag (`8 + item_bytes`)
    3. **Compact Full**: `preInts = 5`, `serVer = 1` (20-byte preamble + levels + min/max + retained items)
    4. **Historical C++ v1 Single-Item**: `preInts = 5`, `serVer = 1`, `n = 1` (verified against upstream `kll_sketch_double_one_item_v1.sk` and `kll_sketch_float_one_item_v1.sk`)
  - Strict validation rejects truncated buffers, trailing extra bytes, invalid preambles, flag conflicts, invalid `k`/`m`, corrupt level arrays, and `n`/weight mismatches without large allocations.

### Explicit Non-Goals

- **Updatable direct / off-heap MemorySegment format (`serVer = 3`)**: Not implemented; decoding a `serVer = 3` image returns `KllError::UnsupportedFormat`.
- **Generic `KllItemsSketch[T]`**: Not included in this library.
- **Distributed aggregation service**: Out of scope; this is a standalone, zero-external-dependency core library.

## Installation

Add `lycvvt/kll_sketch` to your MoonBit module from [mooncakes.io](https://mooncakes.io/docs/lycvvt/kll_sketch):

```bash
moon add lycvvt/kll_sketch
```

Then import it in your package's `moon.pkg`:

```moonbit
import {
  "lycvvt/kll_sketch",
}
```

## Quick Start

```moonbit
let sketch = @kll_sketch.KllDoublesSketch::new(k=200)
for i = 1; i <= 10000; i = i + 1 {
  sketch.update(i.to_double())
}

let p50 = sketch.get_quantile(0.5, criteria=Inclusive)
let p99 = sketch.get_quantile(0.99, criteria=Inclusive)
let rank = sketch.get_rank(5000.0, criteria=Exclusive)
let pmf = sketch.get_pmf([2500.0, 5000.0, 7500.0])

// Compact binary serialization (compatible with Apache DataSketches Java)
let bytes = sketch.to_bytes()
let restored = @kll_sketch.KllDoublesSketch::from_bytes(bytes)
```

## Build, Test, and Run Examples

Requires MoonBit compiler `>= 1.0.0-rc3`.

```bash
# Format check & strict type check
moon fmt --check
moon check --deny-warn --target all

# Build library and examples
moon build

# Run full test suite across all targets (wasm, wasm-gc, js, native) in debug & release
moon test --target all
moon test --target all --release

# Run included examples
moon run examples/basic
moon run examples/serde_merge
moon run examples/latency_monitor
```

## Repository Layout

```text
.
├── moon.mod                  # Module manifest (lycvvt/kll_sketch)
├── moon.pkg                  # Root package configuration
├── kll_error.mbt             # Structured KllError suberror & Show impl
├── search_criteria.mbt       # SearchCriteria::Inclusive / Exclusive
├── kll_helper.mbt            # KLL capacity math, error bounds, PRNG, weight validation
├── inequality_search.mbt     # Duplicate-safe LT/LE/GE/GT binary search
├── preamble.mbt              # Little-endian binary codec & strict image validator
├── partition_boundaries.mbt  # Range-partition boundaries (PartitionBoundaries[T])
├── kll_doubles.mbt           # KllDoublesSketch implementation
├── kll_floats.mbt            # KllFloatsSketch implementation
├── kll_longs.mbt             # KllLongsSketch implementation
├── kll_test.mbt              # Functional, accuracy, edge-case & merge tests
├── kll_corrupt_wbtest.mbt    # Adversarial corrupt-image & invalid-query tests
├── kll_interop_test.mbt      # Historical v1 & Apache DataSketches Java 9.1.0 interop tests
├── testdata/                 # Upstream historical C++ v1 .sk binary fixtures
├── examples/
│   ├── basic/                # Quantiles, ranks, CDF/PMF, and summary example
│   ├── serde_merge/          # Compact SerDe round-trip & different-k merge example
│   └── latency_monitor/      # Multi-node HTTP latency aggregation & SLA bucket example
├── .github/workflows/ci.yml  # Cross-OS, multi-target CI workflow
├── LICENSE                   # Apache-2.0 license
└── NOTICE                    # Attribution to Apache DataSketches
```

## Cross-Language Verification

Bidirectional binary compatibility has been verified against `org.apache.datasketches:datasketches-java:9.1.0`:
- **Java → MoonBit**: Empty, single-item, exact-mode, estimation-mode, merged different-`k` sketches across Doubles/Floats/Longs, plus historical C++ v1 fixtures (`testdata/*.sk`), verified in `kll_interop_test.mbt`.
- **MoonBit → Java**: 19 MoonBit-serialized compact sketches across Doubles/Floats/Longs and multiple `k`/`n` configurations verified with `Kll*Sketch.heapify` in Java, matching metadata and `INCLUSIVE`/`EXCLUSIVE` query results identically.

## License & Attribution

Licensed under the [Apache License, Version 2.0](LICENSE).

This library is an independent pure MoonBit implementation referencing the algorithms, wire format, and test vectors of [Apache DataSketches Java](https://github.com/apache/datasketches-java) (Apache-2.0). See [NOTICE](NOTICE) for details.
