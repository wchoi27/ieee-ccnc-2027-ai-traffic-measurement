# Mobile AI Traffic over Commercial 5G: Cross-Layer Dataset

Measurement data for the paper **"Characterizing Mobile AI Traffic over Commercial 5G: A
Cross-Layer Field Measurement"** (IEEE CCNC 2027).

Three handsets (Motorola Edge 2024), one per commercial 5G carrier, sent LLM inference requests
(text, image, video, voice, agent and hosted-API workloads) to an instrumented vLLM server. Every
request was recorded at four layers at once: the server's own timestamps, the handset
application, the IP layer (on-device capture), and the modem (Qualcomm diagnostic log). The
dataset covers the **10 sessions at 8 stationary sites** analysed in the paper: 30
carrier-sessions and 3,000 requests, collected in the New York metropolitan area in August 2026.

## Citation

```bibtex
@inproceedings{choi2027mobileai,
  title     = {Characterizing Mobile {AI} Traffic over Commercial {5G}:
               A Cross-Layer Field Measurement},
  author    = {Choi, Wonyul and Pham, Van-Quan and Kak, Ahan},
  booktitle = {Proc. IEEE Consumer Communications \& Networking Conference (CCNC)},
  year      = {2027}
}
```

## Files

| file | size | contents |
|---|---|---|
| `tables.tar.gz` | 216 MB | every session's handset logs, server request log, packet tables and radio tables |
| `captures_<session>.tar.gz` | 131–174 MB each (1.5 GB in total) | that session's handset and server packet captures and modem logs |
| `sessions.csv` | | one row per session: paper site label, date, local start time, setting, coordinates |
| `SHA256SUMS` | | checksums of the archives |
| `unpack.sh` | | verifies and extracts whichever archives are present |
| `LICENSE` | | CC BY-NC 4.0 |

Download `tables.tar.gz` (with `SHA256SUMS` and `unpack.sh`) for the logs and tables, and add a
session's `captures_` archive for its packet captures and modem logs. 

`tables.tar.gz` and `captures_` archives are not part of this repository. Download them from https://doi.org/10.5281/zenodo.24848092.

Then:

```bash
bash unpack.sh
```

This extracts everything into `sessions/<session>/`:

```
sessions/<session>/
  driver/     handset application logs                          (tables.tar.gz)
  server/     server request log                                (tables.tar.gz)
              server packet capture                             (captures_<session>.tar.gz)
  parsed/     packet tables and NSG radio tables                (tables.tar.gz)
  pcap/       handset packet captures, one per carrier          (captures_<session>.tar.gz)
  dlf/        modem diagnostic logs, one per carrier            (captures_<session>.tar.gz)
```

## Sessions and carriers

| session | paper site | date | setting |
|---|---|---|---|
| fp-0822 | S1 | 2026-08-22 | suburban |
| mb-0824 | S2 | 2026-08-24 | suburban |
| np-0822 | S3 | 2026-08-22 | suburban |
| np-0823 | S3′ | 2026-08-23 | suburban |
| nyc1-0823 | S4 | 2026-08-23 | dense urban |
| nyc2-0823 | S5 | 2026-08-23 | dense urban |
| nyc3-0823 | S6 | 2026-08-23 | dense urban |
| sh-0823 | S7 | 2026-08-23 | suburban |
| smsta-0823 | S8 | 2026-08-23 | suburban |
| smsta-0824 | S8′ | 2026-08-24 | suburban |

A prime marks a second visit to a site on the following day. Carriers are identified only by
letter (`A`, `B`, `C`, also the first letter of every file name and run id). **A** and **C** are
non-standalone (EN-DC, NR with an LTE anchor); **B** is standalone NR.

## Workloads

Every request carries a run id `<carrier>-<workload>-<8 hex>`, e.g. `A-W3-9ca90c02`, that joins
the handset, server and packet records.

| | workload | transport |
|---|---|---|
| W0 | iperf3 capacity, 12 s per test: TCP ×1, TCP ×8 and UDP, both directions | TCP/UDP |
| W1 | text prompt of 0.2, 2 or 16 kB, streamed response | HTTP/1.1 |
| W2 | CBR voice: 120-byte frames every 20 ms for 180 s, echoed by the server | UDP |
| W3 | JPEG of 0.5, 2, 5 or 10 MB, image inference | HTTP/1.1, /2, /3 |
| W4 | 1080p clip of 10 s or 60 s (16 / 95 MB), fixed prompt, 300-token cap | HTTP/2, /3 |
| W5 | five-hop agent chain; hop 3 uploads a 1.9 MB image | HTTP/1.1, reused connection |
| W6 | semantic description (0.7 kB) vs. raw 2 MB frame, same model | HTTP/1.1 / HTTP/2 |
| T2 | text and image request to a hosted commercial LLM API (`T2text`, `T2image`) | HTTP/1.1 |

The inference server listens on port 8443 (HTTP/1.1, HTTP/2, HTTP/3) and 8444 (W2 echo). W0 also
uses port 8443, on a separate iperf3 server per carrier.

## File formats

All files are JSON Lines unless noted. Timestamps are integer nanoseconds since the Unix epoch
unless a field says otherwise. Three clocks are involved:

* **Handset clock:** `driver/` logs and the handset captures. `driver/clock_<C>_*.jsonl` holds
  the handset-to-server offset probes taken through each session (seven HTTP probes each;
  `rtt`, `off`, `best_off` and `med_off` in ns).
* **Server clock:** `server/server_requests_*.jsonl` and the server capture.
* **Modem clock:** the DLF records. It is not synchronized to the handset clock and can differ by
  up to about 20 s. It can be aligned, for example, by cross-correlating per-grant uplink bytes
  (0xB872/0xB064) with the uplink packets of the handset capture.

### `driver/`

| file | contents |
|---|---|
| `driver_events_<C>_*.jsonl` | every application event: workload start and end, response headers, each streamed chunk's arrival, probe results |
| `clock_<C>_*.jsonl` | clock-offset probes |
| `gps_<C>_*.jsonl` | handset location fixes (`network` provider) |
| `w0_<C>_*.jsonl` | W0 capacity tests, with iperf3's full JSON output |
| `voice_<C>_<run>.jsonl` | W2: a summary line, then each frame's send and receive time |
| `tier2_<C>_*.jsonl` | hosted-API requests: send time, every streamed chunk, time to first token |

For fp-0822 and np-0822, the two sessions of 2026-08-22, each carrier's `tier2_<C>_0822.jsonl`
covers the whole day. Select rows by the session's time span.

### `server/`

`server_requests_<session>.jsonl` has one row per request: `run_id`, `carrier`, `workload`,
`http_version`, `bytes_in`, `bytes_out`, `status`, the carrier's egress address as seen by the
server (`peer`), and five server timestamps: `t_accept` (request line received),
`t_body_complete` (last body byte), `t_vllm_sent` (handed to the model), `t_first_token` and
`t_last_token`.

`testbed_<session>_*.pcap` (in the captures archive) is the server's capture, classic pcap with
Ethernet framing and microsecond timestamps, cut to the session window.

### `parsed/`

| file | contents |
|---|---|
| `pkts_<C>.jsonl` | one row per packet in the handset capture on ports 8443/8444 (inference server and W0): `src`, `dst`, `proto`, `sport`, `dport`, `plen` (transport payload bytes), `iplen`, TCP `seq` and `flags`, `t`, `dir` (`up` toward port 8443/8444) |
| `pkts_SRV.jsonl` | the same for the server capture |
| `nsg_radio_<C>.jsonl` | Network Signal Guru radio measurements: RSRP/RSRQ/SINR, CQI, MCS, PRB, BLER, band, ARFCN, PCI, layer throughputs, for LTE and NR |
| `nsg_events_<C>.jsonl` | RRC and MAC events with details (RACH, SCG addition/modification/release, measurement events) |
| `nsg_location_<C>.jsonl` | NSG's GPS fixes |

### `pcap/`

`<C>_PCAPdroid_*.pcapng` is the handset's IP capture (PCAPdroid in root mode), with raw IP
framing (linktype 101) and microsecond timestamps.

### `dlf/` (modem logs)

`<C>_*.dlf.gz` is the Qualcomm diagnostic log recorded by Network Signal Guru, gzipped. The file
is a flat sequence of records, little-endian:

```
uint16 length      # of the whole record, including these 4 bytes
uint16 log_code
uint64 timestamp   # units of 1/52,428,800 s since 1980-01-06 00:00 UTC
payload[length - 12]
```

Payload layouts differ per log code and per firmware version. The ASN.1 definitions and
byte-order converters in the CellNinja library cover them:
https://github.com/NEMO-LAB-repo/CellNinjia_Asn1_Library. Check each payload's version field
(the first `uint32`) against the layout used. For example, these handsets emit 0xB872 version
196618, which matches the library's `B872_v196616_cb_dcall.c` (24-byte transport block) rather
than `B872_cb_dcall.c`.

The logs contain only these log codes:

| code | content |
|---|---|
| 0xB872 | NR uplink transport blocks per grant, with buffer status report MAC CEs |
| 0xB064 | LTE uplink MAC transport blocks |
| 0xB885, 0xB883, 0xB89B | NR uplink DCI (grants), PUSCH scheduling, UCI (scheduling requests) |
| 0xB890 | NR connected-mode DRX events |
| 0xB889, 0xB88A | NR random access triggers and attempts |
| 0xB881, 0xB888 | NR MAC uplink and downlink statistics |
| 0xB860, 0xB868, 0xB842, 0xB84D | NR PDCP and RLC statistics |
| 0xB0B6 | LTE PDCP uplink delay statistics |
| 0xB886, 0xB89C, 0xB8A7 | further NR L1/L2 records |
| 0x1FFD | file information |

## Privacy

The data was changed from the raw recordings as follows, and in no other way.

* **IPv4 addresses** are replaced one-for-one, so flows stay distinguishable:

  | role | address |
  |---|---|
  | inference server, public address | `192.0.2.1` |
  | inference server, LAN address | `192.0.2.2` |
  | W0 iperf3 server for carrier A / B / C | `198.51.100.1` / `.2` / `.3` |
  | hosted-API endpoint | `203.0.113.N` |
  | handset of carrier A / B / C | `10.1.0.N` / `10.2.0.N` / `10.3.0.N` |
  | carrier egress address seen by the server, carrier A / B / C | `198.18.1.N` / `198.18.2.N` / `198.18.3.N` |

  The server's hostname is `testbed.example.org`, and Ethernet addresses in the server capture
  are `02:00:00:00:00:0N`.
* **Operator names** are replaced by the carrier letter (for example `"operator": "A"`).
* **Packets** are cut after the TCP/UDP header. Payload length remains available from the IP and
  UDP length fields (and as `plen` in the packet tables). Transport checksums are therefore
  invalid. The handset captures keep only traffic to the inference server, the W0 iperf3 server
  and the hosted API. DNS, IPv6, ICMP and other applications' traffic are removed.
* **The server capture** keeps only peers that are one of the handsets. Connections from other
  internet hosts are removed.
* **Modem logs** keep only the log codes listed above. All NAS, RRC and IMS records are
  removed, and with them all subscriber and device identities (IMSI, IMEI, TMSI/GUTI, SIP
  registration). NSG's own decoded log is not included; the `nsg_*` tables are taken from it.
* **Location** is kept as recorded (GPS fixes and site coordinates).

## License

CC BY-NC 4.0; see `LICENSE`.
