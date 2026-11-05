// Checks the line coverage of `lib/` from `coverage/lcov.info`.
//
// Usage:
//   flutter test --coverage --exclude-tags golden
//   dart run tool/check_coverage.dart [--min=100] [--lcov=coverage/lcov.info] [--only=lib/core/data/,lib/session.dart]
//
// - Generated and bootstrap files are excluded (see `_excludedPatterns`).
// - Files under `lib/` that no test loads are counted as 0% covered, so the
//   result reflects the whole app and not only the files the tests import.
// - Exits with code 1 when the total coverage is below the minimum.
import 'dart:io';

final List<RegExp> _excludedPatterns = [
  RegExp( r'\.g\.dart$' ),
  RegExp( r'\.config\.dart$' ),
  RegExp( r'^lib/core/services/firebase_options\.dart$' ),
  RegExp( r'^lib/main\.dart$' ),
];

bool _isExcluded( String path ) => _excludedPatterns.any( ( pattern ) => pattern.hasMatch( path ) );

/// Files with no executable line (only `enum`s or `static const` tables) never get an lcov entry,
/// so they are not reported as "not loaded".
bool _hasNoExecutableCode( String path ) {
  final code = File( path ).readAsStringSync()
      .replaceAll( RegExp( r'//.*' ), '' )
      .replaceAll( RegExp( r'/\*[\s\S]*?\*/' ), '' )
      .replaceAll( RegExp( r'^\s*(import|export|part|library)[^;]*;', multiLine: true ), '' );
  final remaining = _stripEnums( code );
  if ( remaining.trim().isEmpty ) {
    return true;
  }

  // Only `const` declarations (e.g. color/env tables): no function body and no non-const initializer.
  final hasBody = RegExp( r'\)\s*(async\s*\*?|sync\s*\*)?\s*(\{|=>)' ).hasMatch( remaining )
      || RegExp( r'\b(get|set)\s+\w+[^;{]*(\{|=>)' ).hasMatch( remaining );
  final hasRuntimeInitializer = RegExp( r'\b(final|var|late)\s+(?!class\b)[^;{]*=' ).hasMatch( remaining );
  return !hasBody && !hasRuntimeInitializer;
}

/// Removes every top-level `enum X { ... }` block (matching braces, so enhanced enums too).
/// Enhanced enums with methods/getters do get lcov lines, so this only matters when lcov has no entry.
String _stripEnums( String code ) {
  var result = code;
  var match = RegExp( r'enum\s+\w+[^{]*\{' ).firstMatch( result );
  while ( match != null ) {
    var depth = 1;
    var index = match.end;
    while ( index < result.length && depth > 0 ) {
      final char = result[index];
      if ( char == '{' ) {
        depth++;
      }
      if ( char == '}' ) {
        depth--;
      }
      index++;
    }
    result = result.replaceRange( match.start, index, '' );
    match = RegExp( r'enum\s+\w+[^{]*\{' ).firstMatch( result );
  }
  return result;
}

String _normalize( String path ) {
  final normalized = path.replaceAll( r'\', '/' );
  final index = normalized.indexOf( 'lib/' );
  return ( index >= 0 ) ? normalized.substring( index ) : normalized;
}

void main( List<String> args ) {
  final minArg = args.firstWhere( ( arg ) => arg.startsWith( '--min=' ), orElse: () => '--min=100' );
  final minimum = double.parse( minArg.split( '=' ).last );

  final lcovArg = args.firstWhere( ( arg ) => arg.startsWith( '--lcov=' ), orElse: () => '--lcov=coverage/lcov.info' );
  final lcovPath = lcovArg.substring( '--lcov='.length );
  final onlyArg = args.firstWhere( ( arg ) => arg.startsWith( '--only=' ), orElse: () => '--only=' );
  final onlyPrefixes = onlyArg.substring( '--only='.length ).split( ',' ).where( ( prefix ) => prefix.isNotEmpty ).toList();

  final lcov = File( lcovPath );
  if ( !lcov.existsSync() ) {
    stderr.writeln( '$lcovPath not found. Run `flutter test --coverage` first.' );
    exit( 1 );
  }

  // file -> (line -> hit count)
  final Map<String, Map<int, int>> files = {};
  String? current;
  for ( final line in lcov.readAsLinesSync() ) {
    if ( line.startsWith( 'SF:' ) ) {
      current = _normalize( line.substring( 3 ) );
      files.putIfAbsent( current, () => {} );
      continue;
    }

    if ( line.startsWith( 'DA:' ) && current != null ) {
      final parts = line.substring( 3 ).split( ',' );
      final lineNumber = int.parse( parts[0] );
      final hits = int.parse( parts[1] );
      final fileLines = files[current] ?? {};
      fileLines[lineNumber] = ( fileLines[lineNumber] ?? 0 ) + hits;
      files[current] = fileLines;
    }
  }

  final libFiles = Directory( 'lib' )
      .listSync( recursive: true )
      .whereType<File>()
      .map( ( file ) => _normalize( file.path ) )
      .where( ( path ) => path.endsWith( '.dart' ) && !_isExcluded( path ) )
      .where( ( path ) => onlyPrefixes.isEmpty || onlyPrefixes.any( path.startsWith ) )
      .toList()
    ..sort();

  var totalLines = 0;
  var coveredLines = 0;
  final List<String> notLoaded = [];
  final List<String> partial = [];

  for ( final path in libFiles ) {
    final fileLines = files[path];
    if ( fileLines == null ) {
      if ( _hasNoExecutableCode( path ) ) {
        continue;
      }
      notLoaded.add( path );
      continue;
    }

    final total = fileLines.length;
    final covered = fileLines.values.where( ( hits ) => hits > 0 ).length;
    totalLines += total;
    coveredLines += covered;

    if ( covered < total ) {
      final missing = ( fileLines.entries.where( ( entry ) => entry.value == 0 ).map( ( entry ) => entry.key ).toList()..sort() );
      partial.add( '${( 100 * covered / total ).toStringAsFixed( 1 ).padLeft( 5 )}%  $covered/$total  $path  missing: ${missing.join( ',' )}' );
    }
  }

  if ( partial.isNotEmpty ) {
    stdout.writeln( 'Partially covered files:' );
    partial.forEach( stdout.writeln );
  }

  if ( notLoaded.isNotEmpty ) {
    stdout.writeln( '\nFiles not loaded by any test (counted as 0%):' );
    for ( final path in notLoaded ) {
      stdout.writeln( '  $path' );
    }
  }

  final percentage = ( totalLines == 0 ) ? 0.0 : 100 * coveredLines / totalLines;
  stdout.writeln( '\nCovered lines: $coveredLines/$totalLines (${percentage.toStringAsFixed( 2 )}%) in loaded files; '
      '${notLoaded.length} file(s) not loaded.' );

  if ( notLoaded.isNotEmpty || percentage < minimum ) {
    stderr.writeln( 'Coverage below the ${minimum.toStringAsFixed( 0 )}% target or files not loaded by any test.' );
    exit( 1 );
  }

  stdout.writeln( 'Coverage target of ${minimum.toStringAsFixed( 0 )}% reached.' );
}
