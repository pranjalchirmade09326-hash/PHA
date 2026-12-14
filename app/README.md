# PHA Flutter App (Static UI Prototype)

Static Flutter UI prototype for the **Personal Health Agent (PHA)** platform, modeled after the Ant Afu application design and mapped to the PHA multi-agent architecture (LangGraph + Deep Agents, Open Wearables, Kestra, Mem0 JevGate, NVIDIA NeMo Guardrails, FHIR R4 / `fhir-mcp`, and A2UI).

## Screens Included

1. **Ask PHA** (`lib/screens/ask_pha_screen.dart`): Hero greeting card, Shared User State Bus strip, multi-agent Q&A with A2UI `Save to Health Record` confirmation card, and NVIDIA NeMo emergency short-circuiting demo (try typing `"chest pain"`).
2. **Manager** (`lib/screens/manager_screen.dart`): Interactive sub-tabs for **Reminders**, **Weight & Diet**, **Sleep Analysis** (custom-painted 7-day stacked bar chart), and **Family Care**.
3. **Video AI** (`lib/screens/video_ai_screen.dart`): Full-screen Multimodal Perception modal with `Symptom Check`, `Review Meds`, and `Lab Report` modes.
4. **Devices** (`lib/screens/devices_screen.dart`): Open Wearables hub with `HR` / `SpO2` / `HRV` area chart and 8 wearable device categories.
5. **Care** (`lib/screens/care_screen.dart`): Region-aware care navigation (**Doctors**, **Hospitals**, **Pharmacy**, **Insurance**).

## Running Locally

```bash
cd apps/flutter-app
flutter create . --platforms=web,android,ios
flutter pub add a2ui_flutter a2ui_core
flutter pub get
flutter run
```
