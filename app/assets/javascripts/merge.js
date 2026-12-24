$(document).ready(function(){
    $('.merge-controls').each(function(){
        var controls = $(this),
            resource = controls.data('resource'),
            table = $('#' + resource + '-table'),
            button = controls.find('.merge-selected'),
            left = null,
            right = null,
            keepRight = true,
            successMessage = '',
            tableUrl = window.location.href,
            merging = false;

        function refresh(){
            table.find('.merge-entry').each(function(){
                var entry = $(this),
                    id = entry.val(),
                    isSelected = false;
                if(left && left.id === id){
                    left.label = entry.attr('data-label');
                    isSelected = true;
                }
                if(right && right.id === id){
                    right.label = entry.attr('data-label');
                    isSelected = true;
                }
                entry.prop('disabled', merging || isSelected);
            });

            controls.toggle(!!left || !!successMessage);
            controls.find('.merge-editor').toggle(!!left);
            controls.find('.merge-success').text(successMessage).toggle(!!successMessage);
            controls.find('.merge-left').text(left ? left.label : '');
            controls.find('.merge-right').text(right ? right.label : 'Choose another ' + resource.slice(0, -1) + ' below');
            controls.find('.merge-left-status').text(keepRight ? 'Will be removed' : 'Will be kept');
            controls.find('.merge-right-status').text(keepRight ? 'Will be kept' : 'Will be removed');
            controls.find('.merge-direction').prop('disabled', merging)
                .find('.glyphicon').toggleClass('glyphicon-arrow-right', keepRight).toggleClass('glyphicon-arrow-left', !keepRight);
            controls.find('.merge-clear').prop('disabled', merging);
            button.prop('disabled', merging || !left || !right);
        }

        table.on('click', '.merge-entry', function(){
            var entry = $(this),
                selection = { id: entry.val(), label: entry.attr('data-label') };
            if(merging || left && left.id === selection.id || right && right.id === selection.id){
                return;
            }
            if(!left){
                successMessage = '';
                left = selection;
            } else {
                right = selection;
            }
            refresh();
        });

        table.on('click', '.pagination a', function(event){
            event.preventDefault();
            $.get(this.href, null, null, 'script').fail(function(){
                $.notify(DEFAULT_ERROR);
            });
        });

        controls.find('.merge-direction').click(function(){
            keepRight = !keepRight;
            refresh();
        });
        controls.find('.merge-clear').click(function(){
            left = null;
            right = null;
            keepRight = true;
            refresh();
        });
        $(document).ajaxComplete(function(event, response, settings){
            if(settings.type === 'GET' && settings.dataType === 'script' && response.status >= 200 && response.status < 300){
                var link = document.createElement('a');
                link.href = settings.url;
                if(link.pathname === '/' + resource){
                    tableUrl = settings.url;
                }
            }
            refresh();
        });

        button.click(function(){
            if(merging || !left || !right){
                return;
            }
            var target = keepRight ? right : left,
                source = keepRight ? left : right;
            if(!window.confirm('Are you sure you want to permanently delete "' + source.label + '" and move its ' +
                (resource === 'publishers' ? 'titles' : 'games') + ' under "' + target.label + '"? This cannot be undone.')){
                return;
            }

            merging = true;
            refresh();
            $.ajax({
                url: '/admin/' + resource + '/merge',
                method: 'post',
                dataType: 'json',
                data: { ids: [left.id, right.id], target_id: target.id }
            }).done(function(){
                successMessage = 'Merged "' + source.label + '" into "' + target.label + '" successfully.';
                left = null;
                right = null;
                keepRight = true;
                table.find('.merge-entry').filter(function(){
                    return $(this).val() === source.id;
                }).closest('tr').remove();
                refresh();
                $.get(tableUrl, null, null, 'script').fail(function(){
                    $.notify('The merge succeeded, but the list could not be refreshed. Please refresh the page.');
                });
            }).fail(function(response){
                $.notify(response.responseJSON && response.responseJSON.error || DEFAULT_ERROR);
            }).always(function(){
                merging = false;
                refresh();
            });
        });
    });
});
