# SwiftUI nativo pur sviluppando senza Mac

L'app è in SwiftUI, compilata e testata su GitHub Actions e installata da Windows, anche se nessuno può eseguirla in locale. Flutter o React Native avrebbero permesso di provare l'interfaccia dal PC, ma il cuore dell'app sono funzioni di iOS (scanner, riconoscimento del testo, Face ID) che lì passerebbero da plugin. Il prezzo accettato è un ciclo di prova più lento, mitigato dagli screenshot del simulatore prodotti in CI.
