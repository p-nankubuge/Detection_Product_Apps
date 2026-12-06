# Payoneer exclusions on global DI telltales (CHNGE for ESM-7158)

Release: Tue 8 Dec 2026. Change: add the three Payoneer keys to the `public_key TS_NOT_IN` exclusion row of every global DI velocity telltale. Nothing else in any definition changes.

Payoneer keys:

- `EE844FC3-499D-4A4D-A643-D7400F0FD4DE (Login Prod K2)`
- `E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF (CLM Reg K3)`
- `7CC24C4A-611B-41C7-9808-B95722C7861C (K7CC2)`

Definitions read from Dataswan on 6 Dec 2026. If a TT has been edited since, re-read it before pasting and only add the keys.

## Summary

| ID | Telltale | Keys excluded now | Add | Note |
|---|---|---|---|---|
| 6754 | `g-di-medium-risk-signature-exceeding-short-term-threshold` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 6755 | `g-di-high-risk-signature-exceeding-short-term-threshold` | 8 | E3EFEFBF, 7CC24C4A |  |
| 6756 | `g-di-unknown-signature-exceeding-short-term-threshold` | 0 | EE844FC3, E3EFEFBF, 7CC24C4A | no exclusion row yet: add a new first row |
| 6757 | `g-di-medium-risk-signature-exceeding-long-term-threshold` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 6758 | `g-di-unknown-signature-exceeding-long-term-threshold` | 0 | EE844FC3, E3EFEFBF, 7CC24C4A | no exclusion row yet: add a new first row |
| 6759 | `g-di-high-risk-signature-exceeding-long-term-threshold` | 8 | E3EFEFBF, 7CC24C4A |  |
| 6760 | `g-di-medium-risk-signature-exceeding-4x-short-term-threshold` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 6761 | `g-di-high-risk-signature-exceeding-4x-short-term-threshold` | 8 | E3EFEFBF, 7CC24C4A |  |
| 6762 | `g-di-unknown-signature-exceeding-4x-short-term-threshold` | 0 | EE844FC3, E3EFEFBF, 7CC24C4A | no exclusion row yet: add a new first row |
| 6763 | `g-di-medium-risk-signature-exceeding-2x-long-term-threshold` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 6764 | `g-di-unknown-signature-exceeding-2x-long-term-threshold` | 0 | EE844FC3, E3EFEFBF, 7CC24C4A | no exclusion row yet: add a new first row |
| 6766 | `g-di-high-risk-signature-exceeding-2x-long-term-threshold` | 8 | E3EFEFBF, 7CC24C4A |  |
| 20751 | `g-di-dict-31-match-short-term-threshold-exceeded-1x` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20756 | `g-di-dict-31-match-short-term-threshold-exceeded-4x` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20757 | `g-di-dict-31-match-long-term-threshold-exceeded` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20758 | `g-di-dict-15-match-long-term-threshold-exceeded` | 7 | E3EFEFBF, 7CC24C4A |  |
| 20765 | `g-di-dict-15-match-short-term-threshold-exceeded-1x` | 7 | E3EFEFBF, 7CC24C4A |  |
| 20767 | `g-di-dict-15-match-short-term-threshold-exceeded-4x` | 6 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20768 | `g-di-dict-7-match-short-term-threshold-exceeded-1x` | 8 | E3EFEFBF, 7CC24C4A |  |
| 20769 | `g-di-dict-7-match-short-term-threshold-exceeded-4x` | 7 | E3EFEFBF, 7CC24C4A |  |
| 20771 | `g-di-dict-7-match-long-term-threshold-exceeded` | 7 | E3EFEFBF, 7CC24C4A |  |
| 20772 | `g-di-dict-3-match-short-term-threshold-exceeded-1x` | 17 | none (already excluded) |  |
| 20773 | `g-di-dict-3-match-short-term-threshold-exceeded-4x` | 17 | none (already excluded) |  |
| 20774 | `g-di-dict-3-match-long-term-threshold-exceeded` | 17 | none (already excluded) |  |
| 20775 | `g-di-dict-1-match-short-term-threshold-exceeded-1x` | 1 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20776 | `g-di-dict-1-match-short-term-threshold-exceeded-5x` | 1 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20780 | `g-di-dict-1-match-short-term-threshold-exceeded-10x` | 1 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20781 | `g-di-dict-1-match-long-term-threshold-exceeded` | 1 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20782 | `g-di-dict-neg1-match-short-term-threshold-exceeded` | 1 | EE844FC3, E3EFEFBF, 7CC24C4A |  |
| 20783 | `g-di-dict-neg1-match-long-term-threshold-exceeded` | 0 | EE844FC3, E3EFEFBF, 7CC24C4A | no exclusion row yet: add a new first row |

## New definitions (paste the whole definition)

### 6754 `g-di-medium-risk-signature-exceeding-short-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 15,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "key": "location",
    "operator": "TS_EQ",
    "value": "session_setup",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6755 `g-di-high-risk-signature-exceeding-short-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "F5675B21-025B-4843-983C-38D86DEB394B",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_IN",
    "value": [
      7,
      3
    ],
    "type": "list[int]"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6756 `g-di-unknown-signature-exceeding-short-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": -1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6757 `g-di-medium-risk-signature-exceeding-long-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 15,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "key": "location",
    "operator": "TS_EQ",
    "value": "session_setup",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6758 `g-di-unknown-signature-exceeding-long-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": -1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6759 `g-di-high-risk-signature-exceeding-long-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "F5675B21-025B-4843-983C-38D86DEB394B",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_IN",
    "value": [
      7,
      3
    ],
    "type": "list[int]"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "key": "browser_name",
    "operator": "TS_NOT_EQ",
    "value": "Samsung Browser",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6760 `g-di-medium-risk-signature-exceeding-4x-short-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 15,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "key": "location",
    "operator": "TS_EQ",
    "value": "session_setup",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6761 `g-di-high-risk-signature-exceeding-4x-short-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "F5675B21-025B-4843-983C-38D86DEB394B",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_IN",
    "value": [
      7,
      3
    ],
    "type": "list[int]"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "key": "browser_name",
    "operator": "TS_NOT_EQ",
    "value": "Samsung Browser",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6762 `g-di-unknown-signature-exceeding-4x-short-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": -1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6763 `g-di-medium-risk-signature-exceeding-2x-long-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 15,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "key": "location",
    "operator": "TS_EQ",
    "value": "session_setup",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6764 `g-di-unknown-signature-exceeding-2x-long-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": -1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 6766 `g-di-high-risk-signature-exceeding-2x-long-term-threshold`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "F5675B21-025B-4843-983C-38D86DEB394B",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_IN",
    "value": [
      7,
      3
    ],
    "type": "list[int]"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "key": "browser_name",
    "operator": "TS_NOT_EQ",
    "value": "Samsung Browser",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20751 `g-di-dict-31-match-short-term-threshold-exceeded-1x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 31,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20756 `g-di-dict-31-match-short-term-threshold-exceeded-4x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 31,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20757 `g-di-dict-31-match-long-term-threshold-exceeded`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 31,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20758 `g-di-dict-15-match-long-term-threshold-exceeded`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 15,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "location",
    "operator": "TS_EQ",
    "value": "session_setup",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20765 `g-di-dict-15-match-short-term-threshold-exceeded-1x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 15,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "key": "ua",
    "operator": "TS_NOT_CONTAINS",
    "value": "RingApp",
    "type": "string"
  },
  {
    "key": "location",
    "operator": "TS_EQ",
    "value": "session_setup",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20767 `g-di-dict-15-match-short-term-threshold-exceeded-4x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 15,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "key": "location",
    "operator": "TS_EQ",
    "value": "session_setup",
    "type": "string"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20768 `g-di-dict-7-match-short-term-threshold-exceeded-1x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "F5675B21-025B-4843-983C-38D86DEB394B",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 7,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_LESS",
    "value": 4.0,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20769 `g-di-dict-7-match-short-term-threshold-exceeded-4x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 7,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20771 `g-di-dict-7-match-long-term-threshold-exceeded`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "519C70B3-B8F5-427B-827F-D2D54AB25D04",
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "B993C75A-9EE6-471C-A277-D0461E54FD17",
      "1B154715-ACB4-2706-19ED-0DC7E3F7D855",
      "54B78A70-0DD3-455D-BA99-AB5CB14276CF",
      "B993466D-3658-48FF-B423-60E645D3543B",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 7,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20775 `g-di-dict-1-match-short-term-threshold-exceeded-1x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20776 `g-di-dict-1-match-short-term-threshold-exceeded-5x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 3.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20780 `g-di-dict-1-match-short-term-threshold-exceeded-10x`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 9.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20781 `g-di-dict-1-match-long-term-threshold-exceeded`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": 1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20782 `g-di-dict-neg1-match-short-term-threshold-exceeded`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "E8A64FAC-C713-4EB4-85D2-7458E3579D31",
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": -1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```

### 20783 `g-di-dict-neg1-match-long-term-threshold-exceeded`

```json
[
  {
    "key": "public_key",
    "operator": "TS_NOT_IN",
    "value": [
      "EE844FC3-499D-4A4D-A643-D7400F0FD4DE",
      "E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF",
      "7CC24C4A-611B-41C7-9808-B95722C7861C"
    ],
    "type": "list[string]"
  },
  {
    "key": "di_dictionary_num_matched",
    "operator": "TS_EQ",
    "value": -1,
    "type": "int"
  },
  {
    "key": "di_called",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_success",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_is_suspicious",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_breached",
    "operator": "TS_EQ",
    "value": true,
    "type": "boolean"
  },
  {
    "key": "di_short_term_threshold_breached",
    "operator": "TS_EQ",
    "value": false,
    "type": "boolean"
  },
  {
    "key": "di_long_term_threshold_ratio",
    "operator": "TS_GREATER",
    "value": 1.999,
    "type": "float"
  },
  {
    "operator": "#INCLUDE",
    "value": "g-global-telltales-enabled"
  }
]
```
