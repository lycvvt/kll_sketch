///|
/// Range-partition boundaries computed from a KLL sketch for distributed sorting or sharding.
#derive(Debug, Eq)
pub(all) struct PartitionBoundaries[T] {
  /// `num_partitions + 1` boundary values spanning `[min_item, ..., max_item]`.
  boundaries : Array[T]
  /// Cumulative natural ranks `[0, ..., n]` corresponding to each boundary.
  nat_ranks : Array[Int64]
  /// Normalized ranks `[0.0, ..., 1.0]` corresponding to each boundary.
  norm_ranks : Array[Double]
  /// Estimated item count in each of the `num_partitions` partitions.
  num_delta_items : Array[Int64]
  /// Minimum item observed by the sketch.
  min_item : T
  /// Maximum item observed by the sketch.
  max_item : T
  /// Number of partitions requested.
  num_partitions : Int32
  /// Search criterion used to derive the boundaries.
  criteria : SearchCriteria
}

///|
fn build_partition_ranks(
  num_partitions : Int32,
  total_n : Int64,
) -> (Array[Double], Array[Int64], Array[Int64]) raise KllError {
  let norm_ranks = equally_spaced_ranks(num_partitions)
  let nat_ranks = Array::make(num_partitions + 1, 0L)
  let delta_items = Array::make(num_partitions, 0L)
  nat_ranks[0] = 0L
  nat_ranks[num_partitions] = total_n
  for i = 1; i < num_partitions; i = i + 1 {
    nat_ranks[i] = (norm_ranks[i] * total_n.to_double()).round().to_int64()
  }
  for i = 0; i < num_partitions; i = i + 1 {
    delta_items[i] = nat_ranks[i + 1] - nat_ranks[i]
  }
  (norm_ranks, nat_ranks, delta_items)
}
