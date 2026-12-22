///|
/// Errors raised by KLL sketch construction, update, merge, query, and binary deserialization.
#derive(Debug, Eq)
pub suberror KllError {
  /// Parameter `k` is outside the valid range `[8, 65535]`.
  InvalidK(Int32)
  /// Parameter `m` is not the required value `8`.
  InvalidM(Int32)
  /// Attempted a query that requires at least one item on an empty sketch.
  EmptySketch(String)
  /// Normalized rank is `NaN` or outside `[0.0, 1.0]`.
  InvalidRank(Double)
  /// Split points array contains `NaN` or is not strictly monotonically increasing.
  InvalidSplitPoints(String)
  /// Invalid argument (e.g. non-positive weight, `NaN` query value, invalid bounds).
  InvalidArgument(String)
  /// Attempted to merge a sketch into itself.
  SelfMerge
  /// Total item count `n` would overflow signed 64-bit integer (`Int64::max_value()`).
  CountOverflow(String)
  /// Serialized KLL binary image is malformed, truncated, has trailing bytes, or violates invariants.
  CorruptImage(String)
  /// Serialized format is valid in DataSketches but explicitly unsupported (e.g. `serVer = 3` updatable direct format).
  UnsupportedFormat(String)
}

///|
pub impl Show for KllError with fn output(self, logger) {
  match self {
    InvalidK(k) =>
      logger.write_string("InvalidK(\{k}): k must be in [8, 65535]")
    InvalidM(m) => logger.write_string("InvalidM(\{m}): m must be 8")
    EmptySketch(msg) => logger.write_string("EmptySketch: \{msg}")
    InvalidRank(r) =>
      logger.write_string("InvalidRank(\{r}): rank must be in [0.0, 1.0]")
    InvalidSplitPoints(msg) => logger.write_string("InvalidSplitPoints: \{msg}")
    InvalidArgument(msg) => logger.write_string("InvalidArgument: \{msg}")
    SelfMerge =>
      logger.write_string("SelfMerge: cannot merge a sketch into itself")
    CountOverflow(msg) => logger.write_string("CountOverflow: \{msg}")
    CorruptImage(msg) => logger.write_string("CorruptImage: \{msg}")
    UnsupportedFormat(msg) => logger.write_string("UnsupportedFormat: \{msg}")
  }
}
