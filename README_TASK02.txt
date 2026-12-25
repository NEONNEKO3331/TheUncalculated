THE UNCALCULATED - TASK 02 CARD SYSTEM
========================================

This ZIP contains Task 02 files to merge into your existing Godot project.
It is an additions package, not a replacement for your Task 01 project.

INSTALL
1. Close the running game (you may keep Godot open).
2. Extract this ZIP.
3. Copy the folders inside TheUncalculated_Task02 into your existing
   TheUncalculated project root.
4. Allow Windows to merge folders. Do not delete your Task 01 files.
5. Open Godot and wait for the filesystem scan/import to finish.
6. Open res://scenes/cards/card_test.tscn and press F6 to run it.

TEST
- Hover a card: it should enlarge slightly.
- Click a card: it should show a gold selection border.
- Drag a card and drop it in the hand: it should be placed at the end.
- Check the Output panel for the selected card name.

FILES
- scripts/cards/card_data.gd: shared card data resource class
- scripts/cards/card.gd: reusable card UI and interaction
- scripts/cards/card_hand.gd: hand container drag/drop receiver
- scenes/cards/card.tscn: reusable card scene
- scenes/cards/card_test.tscn: isolated test scene
- resources/cards/*.tres: eight sample cards

NOTES
- This task does not change your Main Menu or Prototype Room.
- Drag and drop currently demonstrates card reordering inside the hand.
- Mathematical expression validation and combat effects are later tasks.
- If Godot reports a parse/resource error, send the full error text and
  a screenshot of the FileSystem panel.
