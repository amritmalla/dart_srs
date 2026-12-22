# Exceptions

| Type | When it typically occurs |
|------|---------------------------|
| **`CardNotFoundException`** | **`SRSEngine`** or preview API asked for a **`cardId`** not present in **`CardStateStore`**. |
| **`SessionStateException`** | Invalid **`StudySession`** transition (e.g. **`submitReview`** after completion, **`pause`** when not active). |
| **`InvalidConfigurationException`** | **`FSRS6Config`** failed validation (bad weight count, retention range, empty steps, etc.), or **`SM2Algorithm`** got a **`maximumInterval`** of 0 or less. |
| **`SRSEngineNotInitializedException`** | Part of the public API; the current **`SRSEngine`** implementation does not throw it (reserved for stricter lifecycle checks if added later). |

Logging failures in **`ReviewLogger`** are **not** thrown to callers; they are swallowed so reviews still persist. Implement robust logging internally if needed.
