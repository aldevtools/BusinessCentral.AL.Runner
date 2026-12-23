// Table extension 54136 of corpus PR 2259 (tests/al-language-xapp-b/FkxXbDateRowExt.al): a key on the Date field of another app's
// table, and a Date field and a key on it.
tableextension 50391 "FND XB Date Row Ext" extends "FND XA Date Row"
{
    fields { field(50391; "FND XB D"; Date) { } }
    keys
    {
        key(FndBaseFieldKey; D2) { }
        key(FndOwnFieldKey; "FND XB D") { }
    }
}
