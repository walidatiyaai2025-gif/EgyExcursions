<?php
if (!defined('ABSPATH')) exit;

class EGY_Trip_Builder_Widget extends \Elementor\Widget_Base {
    public function get_name(){ return 'egy_trip_builder'; }
    public function get_title(){ return 'Egy Trip Builder'; }
    public function get_icon(){ return 'eicon-form-horizontal'; }
    public function get_categories(){ return ['general']; }
    public function get_keywords(){ return ['egy','trip','booking','excursion']; }
    protected function register_controls(){
        $this->start_controls_section('content',['label'=>'Content']);
        $this->add_control('notice',['type'=>\Elementor\Controls_Manager::RAW_HTML,'raw'=>'The destinations, prices, vehicles, guides, workshops and restaurants are managed from WordPress → Custom Trips.','content_classes'=>'elementor-panel-alert elementor-panel-alert-info']);
        $this->end_controls_section();
    }
    protected function render(){ echo do_shortcode('[egy_custom_trip_builder]'); }
}
