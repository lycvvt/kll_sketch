///|
/// Inequality search over sorted cumulative weights (`Array[Int64]`) with `Double` key.
/// Matches Apache DataSketches `InequalitySearch.GE` and `InequalitySearch.GT`.
fn search_cum_weights_ge(arr : Array[Int64], v : Double) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v <= arr[lo].to_double() {
          lo
        } else {
          -1
        }
      } else if v <= arr[lo].to_double() {
        lo
      } else if v <= arr[hi].to_double() {
        hi
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    let a = arr[mid].to_double()
    let b = arr[mid + 1].to_double()
    if v <= a {
      hi = mid
    } else if b < v {
      lo = mid + 1
    } else {
      return mid + 1
    }
  }
  -1
}

///|
fn search_cum_weights_gt(arr : Array[Int64], v : Double) -> Int32 {
  let mut lo = 0
  let mut hi = arr.length() - 1
  while lo <= hi {
    if hi - lo <= 1 {
      return if lo == hi {
        if v < arr[lo].to_double() {
          lo
        } else {
          -1
        }
      } else if v < arr[lo].to_double() {
        lo
      } else if v < arr[hi].to_double() {
        hi
      } else {
        -1
      }
    }
    let mid = lo + (hi - lo) / 2
    let a = arr[mid].to_double()
    let b = arr[mid + 1].to_double()
    if v < a {
      hi = mid
    } else if b <= v {
      lo = mid + 1
    } else {
      return mid + 1
    }
  }
  -1
}
