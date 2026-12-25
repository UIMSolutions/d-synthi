# UML

## Komponenten
```mermaid
flowchart LR
  Browser["Browser / webview"] -->|HTTP, WebSocket| Web[presentation.web]
  CLI[presentation.cli] --> T([TranslatorPort])
  Web --> C([SynthControlPort])
  Web --> T
  C -.-> UC[ControlSynthesizer]
  T -.-> TS[TranslationService]
  UC --> D[domain.Synthesizer]
  UC --> Rec[domain.Recorder]
  UC --> A([AudioOutputPort])
  TS --> R([TranslationRepository])
  A -.-> SDL[SdlAudioOutput]
  R -.-> E[EmbeddedTranslationRepository]
  R -.-> F[FileTranslationRepository]
```
Durchgezogen: verwendet. Gestrichelt: wird umgesetzt von.

## Domäne
```mermaid
classDiagram
  Synthesizer *-- "8" Voice
  Synthesizer *-- Lfo
  Synthesizer ..> FilterCoefficients
  Voice *-- Envelope
  Voice *-- Filter
  Lfo --> LfoTarget
  Synthesizer --> Waveform
  Recorder --> TransportState
  class Synthesizer { noteOn() noteOff() setWaveform() setFilter() setLfo() setEnvelope() render() }
  class Recorder { prepare() record() play() stop() process() }
```

## Note anschlagen
```mermaid
sequenceDiagram
  participant B as Browser
  participant W as WebServer
  participant U as ControlSynthesizer
  participant S as Synthesizer
  participant A as SDL-Audio-Thread
  B->>W: {"t":"noteOn","note":60}
  W->>U: noteOn(60)
  U->>S: noteOn(60) (mit Sperre)
  A->>U: render(Puffer)
  U->>S: render(Puffer) (mit Sperre)
  Note over U: Recorder.process(Puffer) nimmt auf oder mischt zu
```
