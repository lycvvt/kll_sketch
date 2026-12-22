///|
/// Search criteria for quantile, rank, PMF, and CDF queries, aligned with Apache DataSketches.
///
/// - `Inclusive`: `get_rank(v)` returns the normalized weight of all items `<= v`;
///   `get_quantile(r)` returns the smallest item whose cumulative weight is `>= ceil(r * n)`.
/// - `Exclusive`: `get_rank(v)` returns the normalized weight of all items `< v`;
///   `get_quantile(r)` returns the smallest item whose cumulative weight is `> floor(r * n)`.
#derive(Debug, Eq)
pub(all) enum SearchCriteria {
  Inclusive
  Exclusive
}
