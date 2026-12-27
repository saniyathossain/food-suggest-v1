import 'package:pathya/domain/search.dart';
import 'package:pathya/generated/dtos.dart';

enum RecipeSort { quickest, fewest, easiest, kcalLow, video, az }

/// What the list of recipes is narrowed to. With [isForMe] only those stay that nothing speaks against for the conditions of the reader.
typedef RecipeFilter = ({String words, RecipeKind? kind, bool isForMe, RecipeSort sort});

const RecipeFilter allRecipes = (words: '', kind: null, isForMe: false, sort: RecipeSort.quickest);

const recipeKinds = [RecipeKind.main, RecipeKind.side, RecipeKind.breakfast, RecipeKind.snack, RecipeKind.drink];

bool fitsMe(RecipeCardDto recipe, Set<String> mine) => !recipe.fit.any((fit) => fit.verdict == Verdict.avoid && mine.contains(fit.condition.slug));

List<RecipeCardDto> narrowedRecipes(List<RecipeCardDto> recipes, RecipeFilter filter, Set<String> mine) => [
  for (final recipe in recipes)
    if ((filter.kind == null || recipe.kind == filter.kind) &&
        (!filter.isForMe || fitsMe(recipe, mine)) &&
        isAbout('${recipe.title} ${recipe.summary}', filter.words))
      recipe,
]..sort(_orders[filter.sort]);

final Map<RecipeSort, int Function(RecipeCardDto, RecipeCardDto)> _orders = {
  RecipeSort.quickest: _quicker,
  RecipeSort.fewest: (one, other) => one.ingredientCount.compareTo(other.ingredientCount),
  RecipeSort.easiest: (one, other) {
    final byLevel = one.difficulty.index.compareTo(other.difficulty.index);
    return byLevel != 0 ? byLevel : _quicker(one, other);
  },
  // one that was never weighed comes last
  RecipeSort.kcalLow: (one, other) => (one.kcal ?? double.infinity).compareTo(other.kcal ?? double.infinity),
  RecipeSort.video: (one, other) => one.hasVideo == other.hasVideo ? _quicker(one, other) : (one.hasVideo ? -1 : 1),
  RecipeSort.az: (one, other) => one.title.compareTo(other.title),
};

int _quicker(RecipeCardDto one, RecipeCardDto other) => one.minutes.compareTo(other.minutes);

/// How a dish sits with the conditions: the reader's own first, then the gravest.
List<RecipeFitDto> fitsInOrder(List<RecipeFitDto> fits, Set<String> mine) => [...fits]
  ..sort((one, other) {
    final isMine = mine.contains(one.condition.slug);
    if (isMine != mine.contains(other.condition.slug)) return isMine ? -1 : 1;
    return one.verdict.index.compareTo(other.verdict.index);
  });
