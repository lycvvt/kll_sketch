///|
fn main {
  try {
    // Merge two KllLongsSketch instances with different k values
    let shard_a = @kll.KllLongsSketch::new(k=200)
    let shard_b = @kll.KllLongsSketch::new(k=100)
    for i = 0; i < 5000; i = i + 1 {
      shard_a.update(i.to_int64())
      shard_b.update((5000 + i).to_int64())
    }

    // Serialize shard_b to Apache DataSketches compact binary format and deserialize
    let bytes_b = shard_b.to_bytes()
    let restored_b = @kll.KllLongsSketch::from_bytes(bytes_b)
    println(
      "Serialized shard_b: \{bytes_b.length()} bytes, restored n=\{restored_b.get_n()}",
    )

    shard_a.merge(restored_b)
    println(
      "Merged sketch: n=\{shard_a.get_n()}, k=\{shard_a.get_k()}, min_k=\{shard_a.get_min_k()}, min=\{shard_a.get_min_item()}, max=\{shard_a.get_max_item()}",
    )
    println(
      "Merged p50=\{shard_a.get_quantile(0.5)}, rank(5000)=\{shard_a.get_rank(5000L)}",
    )

    // Also demonstrate KllFloatsSketch compact & serVer=3 updatable round-trip
    let fsk = @kll.KllFloatsSketch::new(k=128)
    for i = 1; i <= 2000; i = i + 1 {
      fsk.update(Float::from_int(i))
    }
    let f_bytes = fsk.to_bytes()
    let f_rt = @kll.KllFloatsSketch::from_bytes(f_bytes)
    let f_upd_bytes = fsk.to_updatable_bytes()
    let f_upd_rt = @kll.KllFloatsSketch::from_bytes(f_upd_bytes)
    println(
      "Floats compact: \{f_bytes.length()} bytes (p50=\{f_rt.get_quantile(0.5)}), updatable serVer=3: \{f_upd_bytes.length()} bytes (p50=\{f_upd_rt.get_quantile(0.5)})",
    )
  } catch {
    e => println("Error: \{e}")
  }
}
