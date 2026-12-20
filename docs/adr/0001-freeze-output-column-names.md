# Freeze output column names

The rename refactor gives internal variables clear names, but every column in the four outputs keeps its v10 name, title and order, even where the name misleads (`irr_calculated` is the old threshold, old boarder rule estimate). S2P loads the report using the registered production names, which v10 restored at the business's request, and renaming a history table column would split its history. Internal names are mapped to the frozen names once, at the point of output.
