var titleDataSource = new Bloodhound({
        datumTokenizer: Bloodhound.tokenizers.whitespace,
        queryTokenizer: Bloodhound.tokenizers.whitespace,
        prefetch: '../titles.json'
    }),
    publisherDataSource = new Bloodhound({
        datumTokenizer: Bloodhound.tokenizers.whitespace,
        queryTokenizer: Bloodhound.tokenizers.whitespace,
        prefetch: '../publishers.json'
    });

$(document).ready(function(){
    var publisherLookupVersion = 0,
        lastPublisherLookupTitle,
        savingGame = false,
        previousGame;

    function clearPublisherSuggestions(){
        publisherLookupVersion++;
        lastPublisherLookupTitle = undefined;
        $('#g-publisher-suggestions .list-group').text('none');
    }

    function hideGameForm(){
        var inputs = $('#g-form').find('input');
        clearPublisherSuggestions();
        inputs.typeahead('val', '');
        inputs.closest('.form-group').removeClass('has-error').find('.glyphicon-remove').hide();
        $('#g-form').hide();
    }

    $('#g-form-cancel').click(function(){
        hideGameForm();
        adminBarcode(true);
    });

    $('#purge-setup-scanned').change(function(){
        $.get('/admin/purge', { setup_scanned: this.checked }, null, 'script');
    });

    // Check whether the scanned game already exists.
    $('#new-g-barcode').change(function(){
        var barcode_val = $(this).val();

        if(!bc_regex.test(barcode_val)){
            $.notify('Invalid barcode format! Barcode should be at least 7 characters long and only contain alphanumeric characters.', 'warning', 5000);
            $(this).val('');
            return;
        }
        adminBarcode(false);

        $.get('/game/status', { barcode: barcode_val }).success(function(response){
            $.get('/game/display', { barcode: barcode_val, message: response.message, existing_game: true }, null, 'script');
            adminBarcode(true);
        }).error(function(response){
            if(response.status == 400){
                $('#g-form-cancel').show();
                $('#g-form').show().find('[name="title"]').focus();
            }else{
                $.notify(DEFAULT_ERROR, 'danger');
                adminBarcode(true);
            }
        });
    });

    // Submit new game information. On success, hide form and display new info.
    var saveGame = function(){
            if(savingGame){
                return;
            }
            savingGame = true;
            var data = $('#g-form').find('input').serializeArray(),
                barcode_val = $('#new-g-barcode').val();
            data.push({
                name: 'barcode',
                value: barcode_val
            });
            $('#g-form input, #g-form button, #g-form-cancel').prop('disabled', true);
            $('#g-form').find('.form-group').removeClass('has-error').find('.glyphicon-remove').hide();
            $.post('/game/new', data).success(function(response){
                if(response.game){
                    previousGame = response.game;
                    $('#g-form-repeat').show();
                    $('#g-name').html(response.display);
                    hideGameForm();
                    adminBarcode(true);

                    titleDataSource.clearPrefetchCache();
                    titleDataSource.initialize(true);
                    publisherDataSource.clearPrefetchCache();
                    publisherDataSource.initialize(true);
                }else{
                    // got errors
                    $.each(response.errors, function(k, v){
                        var input = $('#g-form').find('[name="' + k + '"]');

                        input.closest('.form-group').addClass('has-error').find('.glyphicon-remove').show();
                    });
                }
            }).error(function(){
                $.notify(DEFAULT_ERROR, 'danger');
            }).always(function(){
                savingGame = false;
                $('#g-form input, #g-form button, #g-form-cancel').prop('disabled', false);
            });
        },
        saveGameByEnter = function(e){
            if(e.keyCode === 13 && $('#g-form').is(':visible')){
                saveGame();
            }
        };
    $('#g-form-save').click(saveGame);
    $('#g-form-repeat').click(function(){
        if(savingGame || !previousGame){
            return;
        }
        clearPublisherSuggestions();
        $('#g-title').typeahead('val', previousGame.name);
        $('#g-publisher').typeahead('val', previousGame.publisher);
        saveGame();
    });
    $('#g-form').find('input[type="text"]').keypress(saveGameByEnter);
    $('#g-form').find('input[type="text"]').on('input typeahead:select typeahead:autocomplete', function(){
        $(this).closest('.form-group').removeClass('has-error').find('.glyphicon-remove').hide();
    });

    $('#g-title').on('input', clearPublisherSuggestions);
    function lookupPublishers(){
        var title = $('#g-title').val(),
            version;
        if(title === lastPublisherLookupTitle){
            return;
        }
        clearPublisherSuggestions();
        if(!$.trim(title)){
            return;
        }
        lastPublisherLookupTitle = title;
        version = publisherLookupVersion;
        $.get('/titles/publishers', { title: title }).success(function(publishers){
            if(version !== publisherLookupVersion || !$('#g-form').is(':visible')){
                return;
            }
            var list = $('#g-publisher-suggestions .list-group');
            if(publishers.length){
                list.empty();
            }
            $.each(publishers, function(index, publisher){
                $('<button type="button" class="btn btn-default"></button>')
                    .text(publisher)
                    .prop('disabled', savingGame)
                    .appendTo(list);
            });
        }).error(function(){
            if(version === publisherLookupVersion){
                lastPublisherLookupTitle = undefined;
                $.notify(DEFAULT_ERROR, 'danger');
            }
        });
    }

    $('#g-title').on('typeahead:select typeahead:autocomplete', lookupPublishers);
    $('#g-publisher').on('focus', lookupPublishers);

    $('#g-publisher-suggestions').on('click', 'button', function(){
        if(savingGame){
            return;
        }
        $('#g-publisher').typeahead('val', $(this).text());
        saveGame();
    });

    $('[name="title"]').typeahead({
        minLength: 1,
        highlight: true,
        hint: false
    },{
        source: titleDataSource
    });

    $('[name="publisher"]').typeahead({
        minLength: 1,
        highlight: true,
        hint: false
    },{
        source: publisherDataSource
    });

});

function adminBarcode(bool){
    var barcode = $('#new-g-barcode');

    barcode.prop('disabled', !bool);
    if(bool){
        $('#g-form-cancel').hide();
        barcode.val('').focus();
    }
}