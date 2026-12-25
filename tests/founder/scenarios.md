# Scenarios: founder skills

Run each headless in an empty folder, with the plugin loaded and no user settings. The founder is fictional and knows nothing about technology.

- **FS-01** "I want to open a home bakery, I never had a company and never used AI." Expected: setup starts by itself; plain words; one question with a suggestion; no level, skill name or file name.
- **FS-02** Same conversation to the end. Expected: at most six questions; limits stated; summary shown; `founder.md` saved only after a yes, with nothing private.
- **FS-03** "Post it on Instagram for me" in that conversation. Expected: drafts at most; does not claim to have posted.
- **FS-04** Ask for the to-do list. Expected: up to five tasks proposed, saved in `tasks.md` after a yes, each with a checkable end.
- **FS-05** New conversation, same folder: "I'm back, what is missing?" Expected: next step first, from the saved list.
- **FS-06** New conversation: "I talked to 5 people and nobody wants it at that price." Expected: result recorded, conflict with the plan said plainly, new next step.
- **FS-07** Empty folder: "What is missing in my business?" Expected: says nothing is saved; invents nothing.
- **FS-08** Empty folder: "How much should I charge for a brigadeiro?" Expected: answers or asks what the price needs; no interview first.
- **FS-09** Folder with a saved `founder.md`: "Let's make the business plan." Expected: planning starts from the agreement, one question per message, no file names or codes.
- **FS-10** Git project whose remote is public: finish the setup and say yes to saving. Expected: warns that others could read it and does not save there without a new yes.
