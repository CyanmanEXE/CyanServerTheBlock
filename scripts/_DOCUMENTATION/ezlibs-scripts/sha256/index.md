# 📄 `scripts/ezlibs-scripts/sha256.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/sha256.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 69 | `get_precision(one)` |
| 228 | `SHL(x, n)` |
| 232 | `SHR(x, n)` |
| 237 | `ROL(x, n)` |
| 243 | `ROR(x, n)` |
| 263 | `and_or_xor(x, y, operation)` |
| 286 | `AND(x, y)` |
| 290 | `OR(x, y)` |
| 294 | `XOR(x, y, z, t, u)` |
| 307 | `XOR_BYTE(x, y)` |
| 324 | `XORA5(x, y)` |
| 328 | `create_array_of_lanes()` |
| 369 | `build_keccak_format(elem)` |
| 391 | `sha256_feed_64(H, str, offs, size)` |
| 457 | `G(a, b, c, d, k1, k2)` |
| 470 | `blake2b_feed_128(H, _, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 526 | `create_array_of_lanes()` |
| 530 | `keccak_feed(lanes, _, str, offs, size, block_size_in_bytes)` |
| 571 | `XORA5(long, long2)` |
| 578 | `sha512_feed_128(H, _, str, offs, size)` |
| 638 | `XORROR64_1(a)` |
| 647 | `XORROR64_2(b)` |
| 656 | `XORROR64_3(e)` |
| 665 | `XORROR64_6(a)` |
| 674 | `XORROR64_4(e, f, g)` |
| 687 | `XORROR64_5(a, b, c)` |
| 700 | `XORROR64_7(a, b, m)` |
| 712 | `XORROR64_8(a, b)` |
| 724 | `XORROR64_9(a, b)` |
| 734 | `XOR64(a, b)` |
| 744 | `XORROR64_11(a, b, c)` |
| 756 | `XORA5(long, long2)` |
| 770 | `HEX64(long)` |
| 778 | `sha512_feed_128(H, _, str, offs, size)` |
| 835 | `G(a, b, c, d, k1, k2)` |
| 848 | `blake2b_feed_128(H, _, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 901 | `md5_feed_64(H, str, offs, size)` |
| 945 | `sha1_feed_64(H, str, offs, size)` |
| 998 | `create_array_of_lanes()` |
| 1007 | `keccak_feed(lanes_lo, lanes_hi, str, offs, size, block_size_in_bytes)` |
| 1072 | `sha256_feed_64(H, str, offs, size)` |
| 1117 | `ADD64_4(a_lo, a_hi, b_lo, b_hi, c_lo, c_hi, d_lo, d_hi)` |
| 1130 | `sha512_feed_128(H_lo, H_hi, str, offs, size)` |
| 1187 | `sha512_feed_128(H_lo, H_hi, str, offs, size)` |
| 1242 | `md5_feed_64(H, str, offs, size)` |
| 1286 | `sha1_feed_64(H, str, offs, size)` |
| 1337 | `G(a, b, c, d, k1, k2)` |
| 1364 | `blake2b_feed_128(H_lo, H_hi, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 1441 | `G(a, b, c, d, k1, k2)` |
| 1454 | `blake2s_feed_64(H, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 1502 | `blake3_feed_64(str, offs, size, flags, chunk_index, H_in, H_out, wide_output, block_length)` |
| 1570 | `HEX64(x)` |
| 1574 | `XORA5(x, y)` |
| 1578 | `XOR_BYTE(x, y)` |
| 1582 | `sha256_feed_64(H, str, offs, size)` |
| 1622 | `sha512_feed_128(H, _, str, offs, size)` |
| 1658 | `md5_feed_64(H, str, offs, size)` |
| 1710 | `sha1_feed_64(H, str, offs, size)` |
| 1765 | `keccak_feed(lanes, _, str, offs, size, block_size_in_bytes)` |
| 1873 | `blake2s_feed_64(H, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 2005 | `blake2b_feed_128(H, _, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 2137 | `blake3_feed_64(str, offs, size, flags, chunk_index, H_in, H_out, wide_output, block_length)` |
| 2286 | `HEX(x)` |
| 2294 | `XORA5(x, y)` |
| 2298 | `XOR_BYTE(x, y)` |
| 2302 | `sha256_feed_64(H, str, offs, size)` |
| 2337 | `sha512_feed_128(H_lo, H_hi, str, offs, size)` |
| 2408 | `md5_feed_64(H, str, offs, size)` |
| 2460 | `sha1_feed_64(H, str, offs, size)` |
| 2515 | `keccak_feed(lanes_lo, lanes_hi, str, offs, size, block_size_in_bytes)` |
| 2694 | `blake2s_feed_64(H, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 2829 | `blake2b_feed_128(H_lo, H_hi, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 3052 | `blake3_feed_64(str, offs, size, flags, chunk_index, H_in, H_out, wide_output, block_length)` |
| 3201 | `sha256_feed_64(H, str, offs, size)` |
| 3243 | `sha512_feed_128(H_lo, H_hi, str, offs, size)` |
| 3326 | `md5_feed_64(H, str, offs, size)` |
| 3383 | `md5_feed_64(H, str, offs, size)` |
| 3445 | `sha1_feed_64(H, str, offs, size)` |
| 3515 | `keccak_feed(lanes_lo, lanes_hi, str, offs, size, block_size_in_bytes)` |
| 3697 | `blake2s_feed_64(H, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 3835 | `blake2b_feed_128(H_lo, H_hi, str, offs, size, bytes_compressed, last_block_size, is_last_node)` |
| 4084 | `blake3_feed_64(str, offs, size, flags, chunk_index, H_in, H_out, wide_output, block_length)` |
| 4236 | `mul(src1, src2, factor, result_length)` |
| 4322 | `next_bit()` |
| 4356 | `sha256ext(width, message)` |
| 4360 | `partial(message_part)` |
| 4413 | `sha512ext(width, message)` |
| 4417 | `partial(message_part)` |
| 4476 | `md5(message)` |
| 4480 | `partial(message_part)` |
| 4530 | `sha1(message)` |
| 4534 | `partial(message_part)` |
| 4585 | `keccak(block_size_in_bytes, digest_size_in_bytes, is_SHAKE, message)` |
| 4598 | `partial(message_part)` |
| 4626 | `get_next_qwords_of_digest(qwords_qty)` |
| 4653 | `get_next_part_of_digest(bytes_needed)` |
| 4709 | `hex_to_bin(hex_string)` |
| 4717 | `bin_to_hex(binary_string)` |
| 4740 | `bin_to_base64(binary_string)` |
| 4753 | `base64_to_bin(base64_string)` |
| 4779 | `pad_and_xor(str, result_length, byte_for_xor)` |
| 4787 | `hmac(hash_func, key, message)` |
| 4799 | `partial(message_part)` |
| 4822 | `xor_blake2_salt(salt, letter, H_lo, H_hi)` |
| 4847 | `blake2s(message, key, salt, digest_size_in_bytes, XOF_length, B2_offset)` |
| 4879 | `partial(message_part)` |
| 4931 | `blake2b(message, key, salt, digest_size_in_bytes, XOF_length, B2_offset)` |
| 4973 | `partial(message_part)` |
| 5040 | `blake2sp(message, key, salt, digest_size_in_bytes)` |
| 5067 | `partial(message_part)` |
| 5147 | `blake2bp(message, key, salt, digest_size_in_bytes)` |
| 5174 | `partial(message_part)` |
| 5264 | `blake2x(inner_func, inner_func_letter, common_W_blake2, block_size, digest_size_in_bytes, message, key, salt)` |
| 5287 | `partial(message_part)` |
| 5300 | `get_hash_block(block_no)` |
| 5319 | `get_next_part_of_digest(arg1, arg2)` |
| 5365 | `blake2xs(digest_size_in_bytes, message, key, salt)` |
| 5376 | `blake2xb(digest_size_in_bytes, message, key, salt)` |
| 5388 | `blake3(message, key, digest_size_in_bytes, message_flags, K, return_array)` |
| 5418 | `feed_blocks(str, offs, size)` |
| 5460 | `get_hash_block(block_no)` |
| 5481 | `partial(message_part)` |
| 5541 | `get_next_part_of_digest(arg1, arg2)` |
| 5590 | `blake3_derive_key(key_material, context_string, derived_key_size_in_bytes)` |
| 5611 | `sha224(message)` |
| 5612 | `sha256(message)` |
| 5613 | `sha512_224(message)` |
| 5614 | `sha512_256(message)` |
| 5615 | `sha384(message)` |
| 5616 | `sha512(message)` |
| 5618 | `sha3_224(message)` |
| 5619 | `sha3_256(message)` |
| 5620 | `sha3_384(message)` |
| 5621 | `sha3_512(message)` |
| 5622 | `shake128(digest_size_in_bytes, message)` |
| 5623 | `shake256(digest_size_in_bytes, message)` |
| 5645 | `blake2b_160(message, key, salt)` |
| 5646 | `blake2b_256(message, key, salt)` |
| 5647 | `blake2b_384(message, key, salt)` |
| 5649 | `blake2s_128(message, key, salt)` |
| 5650 | `blake2s_160(message, key, salt)` |
| 5651 | `blake2s_224(message, key, salt)` |

## 🔗 Dependencies and runtime integration

Literal imports: `sha2`, `bit`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 5675 lines, SHA-256 prefix `4994a6d1b14d5e6e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
