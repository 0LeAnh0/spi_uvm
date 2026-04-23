# SPI Coverage Gap Analysis & Improvement Plan

## Current Status: 60.2% Code Coverage → Target: 90%+

### 1. CRITICAL GAPS TO FIX

#### A. **spi_shift.v** (Highest Priority)
```
Branch Coverage:     74.6% ❌  (16 misses)
Toggle Coverage:     50.3% ❌  (164 misses)  
Expression Coverage: 83.3% ⚠️  (4 misses)
```

**Missing Branch Scenarios:**
- lsb=1 with various cnt values (tx_bit_pos calculation)
- rx_negedge/tx_negedge combinations
- Byte select (byte_sel[0:3]) partial selections
- Character length edge cases (len=0 vs len=127)
- Back-to-back transfers (tip transitions)

**Missing Toggles:**
- data[31:0] bits in parallel load paths
- cnt bit transitions during transfer
- s_out transitions between bit positions

#### B. **spi_clgen.v** (High Priority)
```
Expression Coverage: 52.1% ❌  (11 misses)
Toggle Coverage:     63.1% ⚠️  (28 misses)
```

**Missing:**
- clk_out toggle during transitions
- pos_edge/neg_edge alignment scenarios
- divider edge values (bypass mode, min/max)

#### C. **Functional Coverage Gaps** (Medium Priority)
```
Current: 97.8% (Already excellent!)
Gaps:
- RX data pattern verification: 0%
- Status register bits: 0%
- Interrupt+IE combinations: 0%
- Back-to-back transfers: 0%
```

---

### 2. COVERAGE IMPROVEMENT PLAN

#### Phase 1: Enhanced Functional Coverage
**File:** `spi_cov.sv` enhancements
- [x] Add RX payload coverpoint (data patterns)
- [x] Add status register monitoring
- [x] Add interrupt scenarios
- [x] Add transfer mode interactions

#### Phase 2: New Test Scenarios
**Files:** Add to `spi/tst/` directory
1. `spi_shift_corner_test.sv` - Corner cases for shift register
   - LSB mode with all char_len values
   - RXNEG + TXNEG all combinations (4)
   - Byte select patterns

2. `spi_edge_case_test.sv` - Edge case stimulation
   - Back-to-back transfers
   - Min/max divider + char_len
   - Status transitions

3. `spi_data_pattern_test.sv` - Data coverage
   - Walking bits (0x01, 0x02, ..., 0x80)
   - Alternating patterns (0xAA, 0x55)
   - Boundary values (0x00, 0xFF)

#### Phase 3: Assertion Coverage
- Verify tip flag transitions
- Verify cnt countdowns
- Verify data capture timing

---

### 3. DETAILED IMPROVEMENT CHECKLIST

| Item | Current | Target | Effort | Priority |
|------|---------|--------|--------|----------|
| spi_shift branch | 74.6% | 90%+ | HIGH | P0 |
| spi_shift toggle | 50.3% | 85%+ | MEDIUM | P1 |
| RX payload patterns | 0% | 85%+ | MEDIUM | P1 |
| Status monitoring | 0% | 80%+ | LOW | P2 |
| Functional CGs | 97.8% | 98%+ | LOW | P3 |

---

### 4. IMPLEMENTATION ORDER

1. **TODAY:** Enhance `spi_cov.sv` with missing coverpoints
2. **TODAY:** Create `spi_shift_corner_test.sv` 
3. **LATER:** Create `spi_edge_case_test.sv`
4. **LATER:** Create `spi_data_pattern_test.sv`

---

### 5. EXPECTED OUTCOME

After implementing all improvements:
```
Code Coverage: 60.2% → 90%+
  - spi_shift.v:    74.6% → 92%
  - spi_clgen.v:    52.1% → 88%
  - spi_top.v:      33.3% → 85%

Functional: 97.8% → 99%+
  - RX coverage: 0% → 90%
  - Status: 0% → 85%
  - Patterns: 0% → 80%
```

